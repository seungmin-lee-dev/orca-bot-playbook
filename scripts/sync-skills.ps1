# Copy the shared skills from the manager bot's folder (the only original) to the other bots.
# Edit only the originals, then run this script. Add new bot folders to the lists below.
# Bot folders live under ~/.orca/bots/<folder>. Folder names are shown by `orca bot list`.
$bots = Join-Path $env:USERPROFILE ".orca\bots"
$manager = "manager-bot"                      # folder of the manager bot (holds the originals)
$src = Join-Path $bots "$manager\skills"

# 1) PM-only skills -> every project PM
$pmSkills = @("pm-common", "pr-verify")
$pmBots = @("project-a-pm", "project-b-pm")

# 2) skills every bot shares -> every bot (PMs + specialists)
$allSkills = @("bot-common")
$allBots = $pmBots + @("qa", "reviewer", "security", "dba", "designer", "copy-editor", "researcher")

function Copy-Skill([string]$bot, [string]$skill) {
  if (-not (Test-Path (Join-Path $bots $bot))) { return }
  $dst = Join-Path $bots "$bot\skills\$skill"
  if (Test-Path $dst) {
    $item = Get-Item $dst -Force
    if ($item.LinkType) { cmd /c rmdir "$dst" | Out-Null } else { Remove-Item $dst -Recurse -Force }
  }
  New-Item -ItemType Directory -Force (Join-Path $bots "$bot\skills") | Out-Null
  Copy-Item (Join-Path $src $skill) $dst -Recurse -Force
}

foreach ($b in $pmBots) { foreach ($s in $pmSkills) { Copy-Skill $b $s }; Write-Output "$b : $($pmSkills -join ', ')" }
foreach ($b in $allBots) { foreach ($s in $allSkills) { Copy-Skill $b $s }; Write-Output "$b : $($allSkills -join ', ')" }
