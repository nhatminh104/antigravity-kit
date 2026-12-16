<#
.SYNOPSIS
  Installs or upgrades the kit for Antigravity (IDE, App and CLI share ~/.gemini/config).
  DRY RUN by default: prints what it would do. Add -Apply to make changes.
  Writes only inside ~/.gemini, backs up first, and records what it owns in
  ~/.gemini/agsetup/installed.json so uninstall.ps1 can undo exactly that.

.PARAMETER Apply             Actually write. Without it nothing changes.
.PARAMETER LinkSkillsForIde  The IDE does not read ~/.agents/skills (App and CLI do).
                             Links those skills into ~/.gemini/config/skills.
.EXAMPLE
  .\scripts\install.ps1                         # preview
  .\scripts\install.ps1 -LinkSkillsForIde -Apply
#>
param([switch]$Apply, [switch]$LinkSkillsForIde)
. "$PSScriptRoot\common.ps1"
Assert-SafeSession
$repo = Split-Path $PSScriptRoot -Parent

# Read and check everything before the first write.
$prev = Read-Json $manifestPath
if ($prev -and -not $prev.kitSettings) { throw 'Installed by an early version of the kit. Run uninstall.ps1 -Apply first, then install again.' }
$null = Read-Json $hooksPath
$settingsExisted = Test-Path -LiteralPath $cliSettings
$settings = Read-Json $cliSettings
if (-not $settings) { $settings = [pscustomobject]@{} }
$homeNorm = ($userHome -replace '^[A-Za-z]:', '') -replace '\\', '/'
$want = [IO.File]::ReadAllText("$repo\settings\cli-settings.fragment.json").Replace('{{HOME}}', $homeNorm) | ConvertFrom-Json

# What this version installs.
$rules = @(Get-ChildItem "$repo\rules\global" -Filter *.md | ForEach-Object { [pscustomobject]@{ From = $_.FullName; To = "$config\rules\agsetup-$($_.Name)" } })
$skills = @()
foreach ($s in Get-ChildItem "$repo\skills\custom", "$repo\skills\ponytail" -Directory) {
  $to = "$config\skills\$($s.Name)"
  if ((Test-Path -LiteralPath $to) -and -not (Test-Path -LiteralPath "$to\.agsetup")) { Write-Warning "skip skill $($s.Name): $to exists and is not ours"; continue }
  $skills += [pscustomobject]@{ From = $s.FullName; To = $to; Ponytail = $s.Parent.Name -eq 'ponytail' }
}
$links = @()
if ($LinkSkillsForIde -and (Test-Path "$userHome\.agents\skills")) {
  $links = @(Get-ChildItem "$userHome\.agents\skills" -Directory |
    ForEach-Object { [pscustomobject]@{ From = $_.FullName; To = "$config\skills\$($_.Name)" } } |
    Where-Object { -not (Get-Item -LiteralPath $_.To -Force -ErrorAction SilentlyContinue) -and @($skills.To) -notcontains $_.To })
}
foreach ($p in @($rules.To) + @($skills.To) + $cliSettings, $hooksPath, $manifestPath) { Assert-KitPath $p }
foreach ($l in $links) { Assert-KitPath $l.To -TargetIsLink }

# The kit owns only what was not in the user's settings before the first install.
$before = if ($prev) { $prev.settingsBefore } elseif ($settingsExisted) { $settings | ConvertTo-Json -Depth 100 -Compress } else { $null }
$orig = if ($before) { $before | ConvertFrom-Json } else { [pscustomobject]@{} }
$kit = [ordered]@{}
foreach ($k in $settingKeys) { if ($want.PSObject.Properties[$k]) { $kit[$k] = $want.$k } }
$kit.permissions = [ordered]@{}
foreach ($list in $ruleLists) { $kit.permissions[$list] = @($want.permissions.$list | Where-Object { @($orig.permissions.$list) -notcontains $_ }) }
$manifest = [ordered]@{
  installedAt = (Get-Date).ToString('s'); repo = $repo
  files = @($rules.To); dirs = @($skills.To)
  junctions = @(@($prev.junctions) + @($links.To) | Where-Object { $_ } | Select-Object -Unique)
  hookKeys = @(); settingsBefore = $before; kitSettings = $kit
}

if ($Apply) {
  Backup-Config 'pre-install'
  # Until the end, the manifest lists old and new items: an interrupted run can still be uninstalled.
  $union = [ordered]@{}; foreach ($k in $manifest.Keys) { $union[$k] = $manifest[$k] }
  foreach ($k in 'files', 'dirs', 'hookKeys') { $union[$k] = @(@($prev.$k) + @($manifest[$k]) | Where-Object { $_ } | Select-Object -Unique) }
  Write-Json $manifestPath $union
}

# 1. Remove what an earlier version installed and this one no longer has (e.g. the guard hook).
if ($prev) {
  Remove-KitHooks $prev.hookKeys
  foreach ($f in $prev.files | Where-Object { $_ -and $manifest.files -notcontains $_ }) { Remove-KitFile $f }
  foreach ($d in $prev.dirs | Where-Object { $_ -and $manifest.dirs -notcontains $_ }) { Remove-KitDir $d }
  Remove-KitFile "$kitDir\guard.log"
}

# 2. Rules, skills, links.
foreach ($r in $rules) { Step "rule   $($r.To)"; Write-Text $r.To ([IO.File]::ReadAllText($r.From)) }
foreach ($s in $skills) {
  Step "skill  $($s.To)"
  if (-not $Apply) { continue }
  if (Test-Path -LiteralPath $s.To) { [IO.Directory]::Delete($s.To, $true) }
  New-Item -ItemType Directory -Force $s.To | Out-Null
  [IO.File]::WriteAllText("$($s.To)\.agsetup", 'installed by antigravity-kit')
  Copy-Item "$($s.From)\*" $s.To -Recurse
  if ($s.Ponytail) { Copy-Item "$repo\skills\ponytail\LICENSE" $s.To }
}
foreach ($l in $links) { Step "link   $($l.To) -> $($l.From)"; if ($Apply) { New-Item -ItemType Junction -Path $l.To -Target $l.From | Out-Null } }

# 3. CLI settings: set the safety keys, merge the permission lists, keep everything else.
foreach ($k in $settingKeys) {
  if (-not $kit.Contains($k)) { continue }
  $old = if ($settings.PSObject.Properties[$k]) { "'$($settings.$k)'" } else { 'not set' }
  Step "settings.json: $k = '$($kit[$k])' (was: $old)"
  Set-Prop $settings $k $kit[$k]
}
if (-not $settings.permissions) { Set-Prop $settings 'permissions' ([pscustomobject]@{}) }
foreach ($list in $ruleLists) {
  $wanted = @($want.permissions.$list)
  $stale = @($prev.kitSettings.permissions.$list | Where-Object { $_ -and $wanted -notcontains $_ })
  $cur = @($settings.permissions.$list | Where-Object { $_ })
  $new = @(@($cur | Where-Object { $stale -notcontains $_ }) + $wanted | Where-Object { $_ } | Select-Object -Unique)
  $added = @($new | Where-Object { $cur -notcontains $_ }).Count; $gone = @($cur | Where-Object { $new -notcontains $_ }).Count
  if ($added -or $gone) { Step "settings.json: permissions.$list +$added -$gone rule(s)" }
  Set-Prop $settings.permissions $list $new
}
Write-Json $cliSettings $settings

if ($Apply) {
  Write-Json $manifestPath $manifest
  Write-Host "`nDone. Restart Antigravity and any running agy session. Undo: .\scripts\uninstall.ps1"
} else { Write-Host "`nDry run only. Nothing changed. Re-run with -Apply to install." }
