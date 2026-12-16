# End-to-end test of install.ps1 / uninstall.ps1 in throw-away user folders under %TEMP%. Your real ~/.gemini is never used.
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$root = Join-Path ([IO.Path]::GetTempPath()) ("agkit-test-" + [guid]::NewGuid().ToString('N'))
$realHome = $env:USERPROFILE
$script:bad = 0; $script:n = 0
function Check($name, $ok) { $script:n++; if (-not $ok) { $script:bad++; "FAIL $name" } }
function Put($path, $text) { New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null; [IO.File]::WriteAllText($path, $text) }
function Run($script, [string[]]$a = @()) {
  $ErrorActionPreference = 'Continue'
  $script:out = (& powershell -NoProfile -ExecutionPolicy Bypass -File "$repo\scripts\$script.ps1" @a 2>&1 | Out-String); $script:code = $LASTEXITCODE
}
function New-Home($name) { $h = "$root\$name"; New-Item -ItemType Directory -Force "$h\.gemini\config" | Out-Null; $env:USERPROFILE = $h; $h }
function Json($p) { [IO.File]::ReadAllText($p) | ConvertFrom-Json }
function Norm($p) { (Json $p) | ConvertTo-Json -Depth 50 -Compress }
function Snap($dir) { (Get-ChildItem $dir -Recurse -Force -File | Where-Object FullName -notmatch 'agsetup-backups' | Sort-Object FullName | ForEach-Object { $_.FullName + (Get-FileHash $_.FullName).Hash }) -join "`n" }
$hooksText = '{"orca-status":{"Stop":[{"type":"command","command":"x.cmd","timeout":10}]}}'
$setText = '{"model":"M \u0111","trustedWorkspaces":["D:\\a"],"toolPermission":"always-proceed","permissions":{"allow":["command(mine)"]}}'
try {
  # 1. Install, reinstall, uninstall on a home with existing config.
  $h = New-Home 'normal'; $g = "$h\.gemini"; $set = "$g\antigravity-cli\settings.json"
  Put "$g\config\hooks.json" $hooksText; Put $set $setText; Put "$h\.agents\skills\demo\SKILL.md" 'demo'; Put "$g\config\skills\own\SKILL.md" 'mine'
  $hooks0 = Norm "$g\config\hooks.json"; $set0 = Norm $set; $snap = Snap $h
  Run install @('-LinkSkillsForIde'); Check 'dry run succeeds' ($code -eq 0); Check 'dry run writes nothing' ((Snap $h) -eq $snap)
  Run install @('-LinkSkillsForIde', '-Apply'); Check "install succeeds: $out" ($code -eq 0)
  $s = Json $set
  Check 'asks before commands' ($s.agentMode -eq '' -and $s.PSObject.Properties['agentMode'] -and $s.toolPermission -eq 'request-review')
  Check 'user settings kept' ($s.model -eq "M $([char]0x111)" -and $s.trustedWorkspaces[0] -eq 'D:\a' -and $s.permissions.allow -contains 'command(mine)')
  Check 'deny rule for Windows' ($s.permissions.deny -contains 'write_file(/Windows)')
  Check 'rules installed' ((Test-Path "$g\config\rules\agsetup-safety.md") -and (Test-Path "$g\config\rules\agsetup-core.md"))
  Check 'skill linked' ((Get-Item "$g\config\skills\demo").LinkType -eq 'Junction')
  Check 'hooks untouched by a fresh install' ([IO.File]::ReadAllText("$g\config\hooks.json") -eq $hooksText)
  $after = Norm $set
  Run install @('-Apply'); Check 'reinstall changes nothing in settings' ($code -eq 0 -and (Norm $set) -eq $after)
  # The user adds a rule and agy drops a default key; then uninstall.
  $s = Json $set; $s.permissions.deny += 'command(user-added)'; $s.PSObject.Properties.Remove('allowNonWorkspaceAccess'); Put $set ($s | ConvertTo-Json -Depth 50)
  Run uninstall; Check 'uninstall dry run keeps rules' (Test-Path "$g\config\rules\agsetup-core.md")
  Run uninstall @('-Apply'); Check "uninstall succeeds: $out" ($code -eq 0)
  $s = Json $set; Check 'rule added by the user survives' (@($s.permissions.deny) -join '|' -eq 'command(user-added)')
  $s.permissions.PSObject.Properties.Remove('deny'); Put $set ($s | ConvertTo-Json -Depth 50)
  Check 'settings back to the original' ((Norm $set) -eq $set0)
  Check 'hooks back to the original' ((Norm "$g\config\hooks.json") -eq $hooks0)
  Check 'linked skill source kept' ((Test-Path "$h\.agents\skills\demo\SKILL.md") -and -not (Test-Path "$g\config\skills\demo"))
  Check 'own skill kept' (Test-Path "$g\config\skills\own\SKILL.md")
  Check 'no kit files left' (-not (Test-Path "$g\agsetup") -and -not (Get-ChildItem "$g\config\rules", "$g\config\skills\vet-extension" -File -ErrorAction SilentlyContinue))

  # 2. Upgrade from the previous version, which had the guard hook and other rules.
  $h = New-Home 'upgrade'; $g = "$h\.gemini"; $set = "$g\antigravity-cli\settings.json"
  Put "$g\agsetup\guard.js" 'x'; Put "$g\agsetup\guard.cmd" 'x'; Put "$g\agsetup\guard.log" 'x'; (Get-Item "$g\agsetup\guard.js").IsReadOnly = $true
  Put "$g\config\hooks.json" ($hooksText.Substring(0, $hooksText.Length - 1) + ',"agsetup-guard":{"PreToolUse":[]}}')
  Put $set '{"model":"M","permissions":{"allow":["command(old-kit)","command(mine)"]}}'
  Put "$g\agsetup\installed.json" (@{ files = "$g\agsetup\guard.js", "$g\agsetup\guard.cmd"; dirs = @(); junctions = @(); hookKeys = @('agsetup-guard'); settingsBefore = '{"model":"M"}'
    kitSettings = @{ toolPermission = 'request-review'; permissions = @{ allow = @('command(old-kit)'); ask = @(); deny = @() } } } | ConvertTo-Json -Depth 10)
  Run install @('-Apply'); Check "upgrade succeeds: $out" ($code -eq 0)
  $k = Json "$g\config\hooks.json"; Check 'guard hook removed, other hook kept' (-not $k.PSObject.Properties['agsetup-guard'] -and $k.'orca-status'.Stop[0].command -eq 'x.cmd')
  Check 'guard files removed' (-not (Get-ChildItem "$g\agsetup" -Filter guard*))
  $s = Json $set; Check 'old kit rule removed, user rule kept' ($s.permissions.allow -notcontains 'command(old-kit)' -and $s.permissions.allow -contains 'command(mine)')
  Run uninstall @('-Apply'); Check 'uninstall after upgrade' ((Norm $set) -eq '{"model":"M","permissions":{"allow":["command(mine)"]}}')

  # 3. No config at all: uninstall leaves none behind.
  $h = New-Home 'empty'; Run install @('-Apply'); Run uninstall @('-Apply')
  Check 'empty home stays empty' ($code -eq 0 -and -not (Snap $h))

  # 4. Damaged config: stop and change nothing.
  foreach ($part in 'hooks', 'settings') {
    $h = New-Home "broken-$part"; $g = "$h\.gemini"
    Put "$g\config\hooks.json" $(if ($part -eq 'hooks') { '{ "a": ' } else { $hooksText }); Put "$g\antigravity-cli\settings.json" $(if ($part -eq 'settings') { '{ nope' } else { $setText })
    $snap = Snap $h; Run install @('-Apply'); Check "broken $part stops the install" ($code -ne 0 -and (Snap $h) -eq $snap)
  }

  # 5. Never leave ~/.gemini: a manifest naming outside paths, and a linked config folder.
  $h = New-Home 'escape'; $g = "$h\.gemini"; $victim = "$root\victim"; Put "$victim\system.dll" 'keep'; Put "$victim\.agsetup" 'x'
  foreach ($p in @{ files = @("$victim\system.dll") }, @{ files = @("$g\..\..\victim\system.dll") }, @{ dirs = @($victim) }, @{ junctions = @($victim) }) {
    Put "$g\agsetup\installed.json" (($p + @{ kitSettings = @{ permissions = @{} } }) | ConvertTo-Json -Depth 5)
    foreach ($s in 'uninstall', 'install') { if ($s -eq 'install' -and $p.junctions) { continue }
      Run $s @('-Apply'); Check "$s refuses outside path $($p.Keys)" ($code -ne 0 -and (Test-Path "$victim\system.dll")) }
  }
  $h = New-Home 'linked'; $g = "$h\.gemini"; [IO.Directory]::Delete("$g\config"); New-Item -ItemType Junction -Path "$g\config" -Target $victim | Out-Null
  $snap = Snap $victim; Run install @('-Apply'); Check 'refuses a linked config folder' ($code -ne 0 -and (Snap $victim) -eq $snap)
  [IO.Directory]::Delete("$g\config")
  $env:USERPROFILE = $env:SystemRoot; Run install; Check 'refuses a user folder inside Windows' ($code -ne 0)
} finally {
  $env:USERPROFILE = $realHome
  if ($root -like "$([IO.Path]::GetTempPath())agkit-test-*" -and (Test-Path $root)) {
    Get-ChildItem $root -Recurse -Force -File | ForEach-Object { $_.IsReadOnly = $false }
    [IO.Directory]::Delete($root, $true)
  }
}
"$($script:n - $script:bad)/$($script:n) install checks passed"
if ($script:bad) { exit 1 }
