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
$m = Get-Content $mf -Raw | ConvertFrom-Json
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
if ($m.settingsBefore) {
  Step "settings.json: restore the security keys to their pre-install values (other keys you changed since are kept)"
  if ($Apply) {
    $before = $m.settingsBefore | ConvertFrom-Json
    $cur = Get-Content $cli -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($k in 'toolPermission', 'allowNonWorkspaceAccess', 'enableTerminalSandbox', 'permissions') {
      if ($before.PSObject.Properties[$k]) { $cur | Add-Member -NotePropertyName $k -NotePropertyValue $before.$k -Force }
      elseif ($cur.PSObject.Properties[$k]) { $cur.PSObject.Properties.Remove($k) }
    }
    [IO.File]::WriteAllText($cli, ($cur | ConvertTo-Json -Depth 20), $utf8)
  }
}
if ($Apply) { Remove-Item $mf -Force; 'Uninstalled.' } else { "`nDry run only. Re-run with -Apply." }
