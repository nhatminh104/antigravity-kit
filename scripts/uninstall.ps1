<#
.SYNOPSIS
  Undoes exactly what install.ps1 recorded in ~/.gemini/agsetup/installed.json.
  DRY RUN by default; add -Apply. Backs up the current state first.
  Settings and permission rules you added or changed yourself are kept.
#>
param([switch]$Apply)
. "$PSScriptRoot\common.ps1"
Assert-SafeSession

$m = Read-Json $manifestPath
if (-not $m) { throw "Nothing to uninstall: no manifest at $manifestPath" }
$null = Read-Json $hooksPath
$settings = Read-Json $cliSettings
foreach ($p in @($m.files) + @($m.dirs) + $cliSettings, $hooksPath, $manifestPath | Where-Object { $_ }) { Assert-KitPath $p }
foreach ($j in $m.junctions | Where-Object { $_ }) { Assert-KitPath $j -TargetIsLink }

if ($Apply) { Backup-Config 'pre-uninstall' }

Remove-KitHooks $m.hookKeys
foreach ($j in $m.junctions | Where-Object { $_ }) { Remove-KitJunction $j }
foreach ($d in $m.dirs | Where-Object { $_ }) { Remove-KitDir $d }
foreach ($f in $m.files | Where-Object { $_ }) { Remove-KitFile $f }

if ($settings) {
  $before = if ($m.settingsBefore) { $m.settingsBefore | ConvertFrom-Json } else { [pscustomobject]@{} }
  function Restore-Key([string]$key) {
    if ($before.PSObject.Properties[$key]) { Set-Prop $settings $key $before.$key } else { $settings.PSObject.Properties.Remove($key) }
  }
  if (-not $m.kitSettings) {
    # Manifest from an early version: it did not record what the kit set, so restore these keys as they were.
    Step 'settings.json: restore the security keys to their pre-install values'
    foreach ($k in $settingKeys + 'permissions') { Restore-Key $k }
  } else {
    foreach ($k in $settingKeys) {
      if (-not $m.kitSettings.PSObject.Properties[$k]) { continue }
      # agy drops keys that equal its default, so a missing key is not a change made by the user.
      if ($settings.PSObject.Properties[$k] -and $settings.$k -ne $m.kitSettings.$k) { Step "settings.json: keep $k = '$($settings.$k)' (you changed it)"; continue }
      Step "settings.json: $k back to its pre-install value"
      Restore-Key $k
    }
    if ($settings.permissions) {
      foreach ($list in $ruleLists) {
        $cur = @($settings.permissions.$list | Where-Object { $_ })
        $keep = @($cur | Where-Object { @($m.kitSettings.permissions.$list) -notcontains $_ })
        if ($cur.Count -ne $keep.Count) { Step "settings.json: permissions.$list -$($cur.Count - $keep.Count) rule(s), keeps $($keep.Count) of yours" }
        if ($keep.Count) { Set-Prop $settings.permissions $list $keep } else { $settings.permissions.PSObject.Properties.Remove($list) }
      }
      if (-not @($settings.permissions.PSObject.Properties).Count) { Restore-Key 'permissions' }
    }
  }
  if (-not $m.settingsBefore -and -not @($settings.PSObject.Properties).Count) { Remove-KitFile $cliSettings }
  else { Write-Json $cliSettings $settings }
}

Remove-KitFile "$kitDir\guard.log"
Remove-KitFile $manifestPath
if ($Apply) {
  if ((Test-Path -LiteralPath $kitDir) -and -not (Get-ChildItem -LiteralPath $kitDir -Force)) { [IO.Directory]::Delete($kitDir) }
  Write-Host "`nUninstalled. Backups stay in $gemini\agsetup-backups"
} else { Write-Host "`nDry run only. Nothing changed. Re-run with -Apply to uninstall." }
