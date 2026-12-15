<#
.SYNOPSIS
  Installs this setup into Antigravity (IDE + App + CLI share ~/.gemini/config).
  DRY RUN by default: prints what it would do. Add -Apply to make changes.
  With -Apply it first runs backup.ps1, then records everything it touched in
  ~/.gemini/agsetup/installed.json so uninstall.ps1 can undo exactly that.

.PARAMETER Apply             Actually write. Without it nothing changes.
.PARAMETER NoPonytail        Skip the always-on Ponytail rule and Ponytail skills.
.PARAMETER LinkSkillsForIde  The IDE does not read ~/.agents/skills (App and CLI do).
                             Creates junctions in ~/.gemini/config/skills so your
                             existing skills (Matt Pocock's) also show up in the IDE.
.PARAMETER GuardReads        Also run the guard on every file read (blocks reading SSH keys /
                             credentials in the IDE too). Costs ~0.3 s per read.
.PARAMETER EnableSandbox     Sets enableTerminalSandbox=true for the CLI. Try a session
                             with `agy --sandbox` first: sandboxed commands may lose
                             network or file access your projects need.
.EXAMPLE
  .\scripts\install.ps1                         # preview
  .\scripts\install.ps1 -LinkSkillsForIde -Apply
#>
param([switch]$Apply, [switch]$NoPonytail, [switch]$LinkSkillsForIde, [switch]$EnableSandbox, [switch]$GuardReads)
$ErrorActionPreference = 'Stop'

$repo  = Split-Path $PSScriptRoot -Parent
$h     = $env:USERPROFILE
$cfg   = "$h\.gemini\config"
$home2 = "$h\.gemini\agsetup"
$cliSettings = "$h\.gemini\antigravity-cli\settings.json"
$utf8  = New-Object Text.UTF8Encoding $false
$manifest = [ordered]@{ installedAt = (Get-Date).ToString('s'); repo = $repo; files = @(); dirs = @(); junctions = @(); hookKeys = @(); settingsBefore = $null; kitSettings = $null; backup = $null; originalBackup = $null }

function Step($msg) { Write-Host ("{0} {1}" -f $(if ($Apply) { '[do] ' } else { '[plan]' }), $msg) }
function Write-Utf8($path, $text) { if ($Apply) { New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null; [IO.File]::WriteAllText($path, $text, $utf8) } }
function Read-Json($path) { if ((Test-Path $path) -and (Get-Content $path -Raw).Trim()) { Get-Content $path -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null } }

$nodeCmd = Get-Command node -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $nodeCmd) { throw 'Node.js is required for the guard hook (node not found in PATH). Install it, then re-run.' }
# Absolute path, so a node.exe planted in a workspace can never be picked up by the hook.
$nodeExe = $nodeCmd.Source
if ($nodeExe -match '"') { throw "Unexpected node path: $nodeExe" }

if ($Apply) {
  $manifest.backup = & "$PSScriptRoot\backup.ps1" -Label 'pre-install'
  Write-Host "Backup: $($manifest.backup)"
}

# 1. Always-on rules -> ~/.gemini/config/rules (read by IDE, App and CLI)
$rules = @(Get-ChildItem "$repo\rules\global" -Filter *.md)
if ($NoPonytail) { $rules = $rules | Where-Object Name -ne 'ponytail.md' }
foreach ($r in $rules) {
  $dst = "$cfg\rules\agsetup-$($r.Name)"
  Step "rule   $($r.Name) -> $dst"
  Write-Utf8 $dst ([IO.File]::ReadAllText($r.FullName)); $manifest.files += $dst
}

# 2. Skills -> ~/.gemini/config/skills/<name> (read by IDE, App and CLI)
$skillSrc = @(Get-ChildItem "$repo\skills\custom" -Directory)
if (-not $NoPonytail) { $skillSrc += Get-ChildItem "$repo\skills\ponytail" -Directory }
foreach ($s in $skillSrc) {
  $dst = "$cfg\skills\$($s.Name)"
  if ((Test-Path $dst) -and -not (Test-Path "$dst\.agsetup")) { Write-Warning "skip $($s.Name): $dst exists and is not ours"; continue }
  Step "skill  $($s.Name) -> $dst"
  if ($Apply) {
    New-Item -ItemType Directory -Force $dst | Out-Null
    Copy-Item "$($s.FullName)\*" $dst -Recurse -Force
    if ($s.Parent.Name -eq 'ponytail') { Copy-Item "$repo\skills\ponytail\LICENSE" "$dst\LICENSE" -Force }
    Set-Content "$dst\.agsetup" 'installed by antigravity-setup' -Encoding ascii
  }
  $manifest.dirs += $dst
}

# 3. Optional: expose ~/.agents/skills to the IDE via junctions
if ($LinkSkillsForIde -and (Test-Path "$h\.agents\skills")) {
  foreach ($s in Get-ChildItem "$h\.agents\skills" -Directory) {
    $dst = "$cfg\skills\$($s.Name)"
    if (Test-Path $dst) { continue }
    Step "link   $dst -> $($s.FullName)"
    if ($Apply) { New-Item -ItemType Junction -Path $dst -Target $s.FullName | Out-Null }
    $manifest.junctions += $dst
  }
}

# 4. Guard hook: scripts to ~/.gemini/agsetup, entry merged into hooks.json (other hooks kept)
foreach ($f in 'guard.js', 'guard.cmd') {
  Step "hook   $f -> $home2\$f"
  if ($Apply) {
    New-Item -ItemType Directory -Force $home2 | Out-Null
    $dst = "$home2\$f"
    if (Test-Path $dst) { Set-ItemProperty $dst IsReadOnly $false }
    $text = [IO.File]::ReadAllText("$repo\hooks\$f")
    if ($f -eq 'guard.cmd') {
      if (-not $text.Contains('set "AGSETUP_NODE=node"')) { throw 'guard.cmd template changed: node placeholder not found' }
      $text = $text.Replace('set "AGSETUP_NODE=node"', "set `"AGSETUP_NODE=$nodeExe`"").Replace("`r`n", "`n").Replace("`n", "`r`n")
    }
    [IO.File]::WriteAllText($dst, $text, $utf8)
    Set-ItemProperty $dst IsReadOnly $true
  }
  $manifest.files += "$home2\$f"
}
Step "hook   node = $nodeExe (absolute path written into guard.cmd; hook files set read-only)"
$matcher = 'run_command|write_file|edit_file|replace_file_content|write_to_file|multi_replace_file_content'
if ($GuardReads) { $matcher += '|read_file|view_file' }
Step "hooks.json: guard matcher = $matcher"
$hooksPath = "$cfg\hooks.json"
$hooks = Read-Json $hooksPath; if (-not $hooks) { $hooks = [pscustomobject]@{} }
$frag = ([IO.File]::ReadAllText("$repo\hooks\hooks.fragment.json")).Replace('{{AGSETUP_HOME}}', ($home2 -replace '\\', '/')).Replace('{{MATCHER}}', $matcher) | ConvertFrom-Json
foreach ($p in $frag.PSObject.Properties) {
  Step "hooks.json: add '$($p.Name)' (keeps: $((@($hooks.PSObject.Properties.Name) | Where-Object { $_ -ne $p.Name }) -join ', '))"
  $hooks | Add-Member -NotePropertyName $p.Name -NotePropertyValue $p.Value -Force
  $manifest.hookKeys += $p.Name
}
Write-Utf8 $hooksPath ($hooks | ConvertTo-Json -Depth 20)

# 5. CLI settings: merge security keys, union permission lists, keep everything else
$cur = Read-Json $cliSettings; if (-not $cur) { $cur = [pscustomobject]@{} }
$manifest.settingsBefore = ($cur | ConvertTo-Json -Depth 20 -Compress)
$homeNorm = ($h -replace '^[A-Za-z]:', '') -replace '\\', '/'
$want = ([IO.File]::ReadAllText("$repo\settings\cli-settings.fragment.json")).Replace('{{HOME}}', $homeNorm) | ConvertFrom-Json
foreach ($k in 'toolPermission', 'allowNonWorkspaceAccess') {
  Step "settings.json: $k = $($want.$k) (was: $($cur.$k))"
  $cur | Add-Member -NotePropertyName $k -NotePropertyValue $want.$k -Force
}
if ($EnableSandbox) { Step 'settings.json: enableTerminalSandbox = true'; $cur | Add-Member -NotePropertyName enableTerminalSandbox -NotePropertyValue $true -Force }
$perm = if ($cur.permissions) { $cur.permissions } else { [pscustomobject]@{} }
foreach ($list in 'allow', 'ask', 'deny') {
  $merged = @(@($perm.$list) + @($want.permissions.$list) | Where-Object { $_ } | Select-Object -Unique)
  $added = @($merged | Where-Object { @($perm.$list) -notcontains $_ })
  if ($added.Count) { Step "settings.json: permissions.$list += $($added.Count) rule(s)" }
  if ($merged.Count) { $perm | Add-Member -NotePropertyName $list -NotePropertyValue $merged -Force }
}
$cur | Add-Member -NotePropertyName permissions -NotePropertyValue $perm -Force
Write-Utf8 $cliSettings ($cur | ConvertTo-Json -Depth 20)

$manifestPath = "$home2\installed.json"
$prev = Read-Json $manifestPath
if ($prev) {
  # Re-install over an existing install: keep the ORIGINAL pre-install settings so uninstall can still restore them.
  $manifest.settingsBefore = $prev.settingsBefore
  $manifest.originalBackup = if ($prev.originalBackup) { $prev.originalBackup } else { $prev.backup }
  # Keep tracking what the earlier install created (e.g. junctions this run skipped because they exist).
  foreach ($k in 'files', 'dirs', 'junctions', 'hookKeys') { $manifest[$k] = @(@($prev.$k) + @($manifest[$k]) | Where-Object { $_ } | Select-Object -Unique) }
  Step 'existing install found: keeping its original pre-install settings for uninstall'
} else { $manifest.originalBackup = $manifest.backup }

# What the kit itself set, so uninstall removes only that and keeps rules or values you add later.
$orig = if ($manifest.settingsBefore) { $manifest.settingsBefore | ConvertFrom-Json } else { [pscustomobject]@{} }
$kit = [ordered]@{ toolPermission = $want.toolPermission; allowNonWorkspaceAccess = $want.allowNonWorkspaceAccess; permissions = [ordered]@{} }
if ($EnableSandbox -or ($prev -and $prev.kitSettings -and $prev.kitSettings.PSObject.Properties['enableTerminalSandbox'])) { $kit.enableTerminalSandbox = $true }
foreach ($list in 'allow', 'ask', 'deny') { $kit.permissions[$list] = @($want.permissions.$list | Where-Object { @($orig.permissions.$list) -notcontains $_ }) }
$manifest.kitSettings = $kit
if ($Apply) {
  Write-Utf8 $manifestPath ($manifest | ConvertTo-Json -Depth 10)
  Write-Host "`nDone. Restart Antigravity IDE/App and any running agy session. Undo: .\scripts\uninstall.ps1"
} else {
  Write-Host "`nDry run only. Nothing changed. Re-run with -Apply to install."
}
