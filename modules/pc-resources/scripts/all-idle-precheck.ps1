# "Every agent is idle" precheck (e.g. tell me when it is safe to reboot). ASCII only (Windows PowerShell 5.1).
# exit 0 = no agent is working anywhere (except the bot that owns this automation) -> run.
# exit 1 = some agent is still working, or the check failed -> skip (no agent call).
# Use: --precheck "powershell -NoProfile -ExecutionPolicy Bypass -File <path>\all-idle-precheck.ps1 -SelfFolder ""<this bot's folder name>"""
param([string]$SelfFolder = "")
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
try {
  $raw = orca worktree ps --since 2d --limit 1000 --json 2>$null
  $d = ($raw -join "`n") | ConvertFrom-Json
  $r = $d
  if ($d.PSObject.Properties.Name -contains 'result') { $r = $d.result }
  if (-not $r.worktrees) { Write-Output "precheck: no worktree data -> skip"; exit 1 }
  if ($r.truncated) { Write-Output "precheck: list truncated -> skip"; exit 1 }
  $busy = @()
  foreach ($w in $r.worktrees) {
    if ($SelfFolder -and $w.path -like "*\.orca\bots\$SelfFolder") { continue }
    foreach ($a in @($w.agents)) {
      if ($a -and ([string]$a.state).ToLower() -eq 'working') { $busy += ("{0}:{1}" -f $w.displayName, $a.agentType) }
    }
  }
  Write-Output ("precheck: working agents = {0}" -f $busy.Count)
  if ($busy.Count -eq 0) { exit 0 } else { exit 1 }
} catch {
  Write-Output "precheck: error -> skip"
  exit 1
}
