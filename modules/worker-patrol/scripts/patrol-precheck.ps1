# PM worker patrol precheck.
# exit 0 = this bot has an unfinished worker idle for $IdleMinutes..$MaxIdleMinutes minutes -> run the patrol.
# Workers idle longer than $MaxIdleMinutes were already re-instructed once and recorded as stuck, so they do not trigger a run.
# exit 1 = no unfinished worker, or every unfinished worker was active recently -> skip this run (no agent call, 0 tokens).
# Any error or unknown value -> exit 0 (fail open, so a stuck worker is never missed).
# Keep this file ASCII only: Windows PowerShell 5.1 misreads UTF-8 without BOM.
# Orca runs prechecks with the system console code page (e.g. CP949): force UTF-8 or non-ASCII text in `orca --json` breaks ConvertFrom-Json.
# Use: --precheck "powershell -NoProfile -ExecutionPolicy Bypass -File <bot folder>\skills\worker-patrol\scripts\patrol-precheck.ps1 -Bot ""<PM name>"""
param([string]$Bot = "", [int]$IdleMinutes = 30, [int]$MaxIdleMinutes = 90)
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
$done = @("completed", "succeeded", "failed", "cancelled", "canceled", "stopped", "released", "exited", "done")

function Get-IdleMinutes([string]$text) {
  if (-not $text) { return -1 }
  $t = $text.ToLower().Trim()
  if ($t -eq "just now" -or $t -eq "now") { return 0 }
  $m = [regex]::Match($t, '(\d+)\s*(s|m|h|d)')
  if (-not $m.Success) { return -1 }
  $n = [int]$m.Groups[1].Value
  switch ($m.Groups[2].Value) {
    "s" { return 0 }
    "m" { return $n }
    "h" { return $n * 60 }
    "d" { return $n * 1440 }
  }
  return -1
}

try {
  if ($Bot) { $raw = orca bot work list --bot $Bot --json 2>$null } else { $raw = orca bot work list --json 2>$null }
  $data = ($raw -join "`n") | ConvertFrom-Json
  if (-not $data.ok) { Write-Output "precheck: work list failed -> run patrol"; exit 0 }
  $active = @($data.result.items | Where-Object { $done -notcontains ([string]$_.state).ToLower() })
  if ($active.Count -eq 0) { Write-Output "precheck: no unfinished worker -> skip"; exit 1 }
  foreach ($w in $active) {
    if (-not $w.dispatchId) { Write-Output "precheck: worker without dispatch id -> run patrol"; exit 0 }
    $showRaw = orca orchestration worker-show --dispatch $w.dispatchId --json 2>$null
    $show = ($showRaw -join "`n") | ConvertFrom-Json
    if (-not $show.ok) { Write-Output ("precheck: cannot read {0} -> run patrol" -f $w.dispatchId); exit 0 }
    $idle = Get-IdleMinutes ([string]$show.result.lastActivity)
    if ($idle -lt 0 -or ($idle -ge $IdleMinutes -and $idle -lt $MaxIdleMinutes)) {
      Write-Output ("precheck: {0} idle '{1}' -> run patrol" -f $w.dispatchId, $show.result.lastActivity); exit 0
    }
  }
  Write-Output ("precheck: {0} unfinished worker(s), none idle {1}-{2} min -> skip" -f $active.Count, $IdleMinutes, $MaxIdleMinutes)
  exit 1
} catch {
  Write-Output "precheck: error -> run patrol"
  exit 0
}
