# PM worker patrol precheck.
# exit 0 = this bot has an unfinished worker that needs patrol attention -> run the patrol:
#   1) idle for $IdleMinutes..$MaxIdleMinutes minutes (or unknown idle time),
#   2) early detect: activity is "waiting on its background task" for $BgWaitMinutes+ min while its PR is merged/closed or all CI checks already completed,
#   3) early detect: worker-read non-user output repeats "command not found" 2+ times.
# Workers idle longer than $MaxIdleMinutes were already re-instructed once and recorded as stuck, so they do not trigger a run.
# exit 1 = no unfinished worker, or every unfinished worker is healthy -> skip this run (no agent call, 0 tokens).
# Any error or unknown value -> exit 0 (fail open, so a stuck worker is never missed).
# Keep this file ASCII only: Windows PowerShell 5.1 misreads UTF-8 without BOM.
# Orca runs prechecks with the system console code page (e.g. CP949): force UTF-8 or non-ASCII text in `orca --json` breaks ConvertFrom-Json.
# Use: --precheck "powershell -NoProfile -ExecutionPolicy Bypass -File <bot folder>\skills\worker-patrol\scripts\patrol-precheck.ps1 -Bot ""<PM name>"""
param([string]$Bot = "", [int]$IdleMinutes = 30, [int]$MaxIdleMinutes = 90, [int]$BgWaitMinutes = 15)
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

function Get-PrUrl($workItem) {
  if (-not $workItem.pr) { return "" }
  if ($workItem.pr -is [string]) { return $workItem.pr }
  if ($workItem.pr.url) { return [string]$workItem.pr.url }
  return ""
}

function Test-PrCiFinished([string]$prUrl) {
  if (-not $prUrl) { return $false }
  $m = [regex]::Match($prUrl, 'github\.com/([^/]+/[^/]+)/pull/(\d+)')
  if (-not $m.Success) { return $false }
  $repo = $m.Groups[1].Value
  $prNum = $m.Groups[2].Value
  try {
    $prRaw = gh pr view $prNum -R $repo --json state,statusCheckRollup 2>$null
    if (-not $prRaw) { return $true }
    $prData = ($prRaw -join "`n") | ConvertFrom-Json
    $prState = ([string]$prData.state).ToUpper()
    if ($prState -eq "MERGED" -or $prState -eq "CLOSED") { return $true }
    $checks = @($prData.statusCheckRollup)
    if ($checks.Count -eq 0) { return $false }
    $pendingStatuses = @("QUEUED", "IN_PROGRESS", "PENDING", "WAITING", "REQUESTED")
    foreach ($c in $checks) {
      $st = ([string]$c.status).ToUpper()
      $ctxState = ([string]$c.state).ToUpper()
      if ($pendingStatuses -contains $st -or $ctxState -eq "PENDING") { return $false }
    }
    return $true
  } catch {
    return $true
  }
}

function Test-CommandNotFoundLoop([string]$dispatchId) {
  try {
    $readRaw = orca orchestration worker-read --dispatch $dispatchId --limit 30 --json 2>$null
    if (-not $readRaw) { return $false }
    $read = ($readRaw -join "`n") | ConvertFrom-Json
    if (-not $read.ok -or -not $read.result) { return $false }
    $chunks = New-Object System.Collections.Generic.List[string]
    if ($read.result.transcript -and $read.result.transcript.messages) {
      foreach ($msg in $read.result.transcript.messages) {
        if (([string]$msg.role).ToLower() -eq "user") { continue }
        $chunks.Add(($msg | ConvertTo-Json -Depth 6 -Compress))
      }
    } elseif ($read.result.terminal) {
      $chunks.Add(($read.result.terminal | ConvertTo-Json -Depth 6 -Compress))
    }
    if ($chunks.Count -eq 0) { return $false }
    $combined = $chunks -join "`n"
    $hits = [regex]::Matches($combined, 'command not found', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase).Count
    return ($hits -ge 2)
  } catch {
    return $false
  }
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
    if ($idle -lt $MaxIdleMinutes) {
      $activity = ([string]$show.result.activity).ToLower()
      if ($activity -like "*waiting on its background task*" -and $idle -ge $BgWaitMinutes) {
        $prUrl = Get-PrUrl $w
        if ($prUrl -and (Test-PrCiFinished $prUrl)) {
          Write-Output ("precheck: {0} bg-wait '{1}' with finished PR CI -> run patrol" -f $w.dispatchId, $show.result.lastActivity); exit 0
        }
      }
      if (Test-CommandNotFoundLoop $w.dispatchId) {
        Write-Output ("precheck: {0} repeated 'command not found' -> run patrol" -f $w.dispatchId); exit 0
      }
    }
  }
  Write-Output ("precheck: {0} unfinished worker(s), none stuck -> skip" -f $active.Count)
  exit 1
} catch {
  Write-Output "precheck: error -> run patrol"
  exit 0
}
