<#
.SYNOPSIS
  Undoes exactly what install.ps1 recorded in ~/.gemini/agsetup/installed.json.
  DRY RUN by default; add -Apply. Backs up current state first.
  Junction removal deletes only the link, never the skill it points to.
#>
param([switch]$Apply)
$ErrorActionPreference = 'Stop'
$h = $env:USERPROFILE
$mf = "$h\.gemini\agsetup\installed.json"
if (-not (Test-Path $mf)) { throw "No install manifest at $mf" }
$m = Get-Content $mf -Raw -Encoding UTF8 | ConvertFrom-Json
$utf8 = New-Object Text.UTF8Encoding $false
function Step($msg) { Write-Host ("{0} {1}" -f $(if ($Apply) { '[do] ' } else { '[plan]' }), $msg) }

if ($Apply) { Write-Host "Backup: $(& "$PSScriptRoot\backup.ps1" -Label 'pre-uninstall')" }

foreach ($j in $m.junctions) {
  if ((Test-Path $j) -and (Get-Item $j -Force).LinkType) { Step "unlink $j"; if ($Apply) { [IO.Directory]::Delete($j) } }
}
foreach ($d in $m.dirs) {
  if (Test-Path "$d\.agsetup") { Step "remove $d"; if ($Apply) { Remove-Item $d -Recurse -Force } }
}
foreach ($f in $m.files) { if (Test-Path $f) { Step "remove $f"; if ($Apply) { Set-ItemProperty $f IsReadOnly $false; Remove-Item $f -Force } } }

$hooksPath = "$h\.gemini\config\hooks.json"
if (Test-Path $hooksPath) {
  $hooks = Get-Content $hooksPath -Raw -Encoding UTF8 | ConvertFrom-Json
  foreach ($k in $m.hookKeys) { if ($hooks.PSObject.Properties[$k]) { Step "hooks.json: remove '$k'"; $hooks.PSObject.Properties.Remove($k) } }
  if ($Apply) { [IO.File]::WriteAllText($hooksPath, ($hooks | ConvertTo-Json -Depth 20), $utf8) }
}

$cli = "$h\.gemini\antigravity-cli\settings.json"
if ($m.settingsBefore -and (Test-Path $cli)) {
  $before = $m.settingsBefore | ConvertFrom-Json
  $cur = Get-Content $cli -Raw -Encoding UTF8 | ConvertFrom-Json
  $kit = $m.kitSettings
  function Set-Back($obj, $key, $src) {
    if ($src.PSObject.Properties[$key]) { $obj | Add-Member -NotePropertyName $key -NotePropertyValue $src.$key -Force }
    elseif ($obj.PSObject.Properties[$key]) { $obj.PSObject.Properties.Remove($key) }
  }
  if (-not $kit) {
    # Manifest from an older install: it did not record what the kit set, so restore the keys as before.
    Step 'settings.json: restore the security keys to their pre-install values'
    foreach ($k in 'toolPermission', 'allowNonWorkspaceAccess', 'enableTerminalSandbox', 'permissions') { Set-Back $cur $k $before }
  } else {
    foreach ($k in 'toolPermission', 'allowNonWorkspaceAccess', 'enableTerminalSandbox') {
      if (-not $kit.PSObject.Properties[$k] -or -not $cur.PSObject.Properties[$k]) { continue }
      if ($cur.$k -eq $kit.$k) { Step "settings.json: $k back to its pre-install value"; Set-Back $cur $k $before }
      else { Step "settings.json: keep $k = $($cur.$k) (you changed it after install)" }
    }
    if ($cur.permissions) {
      foreach ($list in 'allow', 'ask', 'deny') {
        $mine = @($kit.permissions.$list)
        $keep = @($cur.permissions.$list | Where-Object { $mine -notcontains $_ })
        $gone = @($cur.permissions.$list).Count - $keep.Count
        if ($gone) { Step "settings.json: permissions.$list -= $gone rule(s) added by the kit (keeps $($keep.Count) of yours)" }
        if ($keep.Count) { $cur.permissions | Add-Member -NotePropertyName $list -NotePropertyValue $keep -Force }
        elseif ($cur.permissions.PSObject.Properties[$list]) { $cur.permissions.PSObject.Properties.Remove($list) }
      }
      if (-not @($cur.permissions.PSObject.Properties).Count -and -not $before.PSObject.Properties['permissions']) { $cur.PSObject.Properties.Remove('permissions') }
    }
  }
  if ($Apply) { [IO.File]::WriteAllText($cli, ($cur | ConvertTo-Json -Depth 20), $utf8) }
}
if ($Apply) { Remove-Item $mf -Force; 'Uninstalled.' } else { "`nDry run only. Re-run with -Apply." }
