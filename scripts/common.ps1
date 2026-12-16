# Shared by install.ps1 and uninstall.ps1. Every write or delete goes through Assert-KitPath:
# nothing outside ~/.gemini can be changed.
$ErrorActionPreference = 'Stop'
$userHome     = $env:USERPROFILE
$gemini       = "$userHome\.gemini"
$config       = "$gemini\config"
$kitDir       = "$gemini\agsetup"
$manifestPath = "$kitDir\installed.json"
$hooksPath    = "$config\hooks.json"
$cliSettings  = "$gemini\antigravity-cli\settings.json"
$settingKeys  = 'agentMode', 'toolPermission', 'allowNonWorkspaceAccess', 'enableTerminalSandbox'
$ruleLists    = 'allow', 'ask', 'deny'

function Step($msg) { Write-Host ("{0} {1}" -f $(if ($Apply) { '[do]  ' } else { '[plan]' }), $msg) }

function Assert-SafeSession {
  $me = New-Object Security.Principal.WindowsPrincipal ([Security.Principal.WindowsIdentity]::GetCurrent())
  if ($me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Do not run this as administrator. Open a normal PowerShell window and try again.' }
  if (-not $userHome -or -not (Test-Path -LiteralPath $userHome -PathType Container)) { throw "User folder not found: '$userHome'" }
  if (([IO.Path]::GetFullPath($userHome) + '\').StartsWith("$env:SystemRoot\", 'OrdinalIgnoreCase')) { throw "Refusing to use a user folder inside Windows: $userHome" }
}

# Throws unless $path is strictly inside ~/.gemini and no folder on the way (or the target itself) is a link leading elsewhere.
function Assert-KitPath([string]$path, [switch]$TargetIsLink) {
  $full = [IO.Path]::GetFullPath($path)
  $root = [IO.Path]::GetFullPath($gemini)
  if (-not $full.StartsWith("$root\", 'OrdinalIgnoreCase')) { throw "Refusing to touch a path outside ${root}: $full" }
  $p = if ($TargetIsLink) { Split-Path $full } else { $full }
  while ($p.Length -ge $root.Length) {
    $item = Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
    if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Refusing to follow a link: $p" }
    $p = Split-Path $p
  }
}

# $null when missing or empty. Throws on broken JSON, so a damaged config is never overwritten.
function Read-Json([string]$path) {
  if (-not (Test-Path -LiteralPath $path)) { return $null }
  $text = [IO.File]::ReadAllText($path)
  if (-not $text.Trim()) { return $null }
  try { $value = $text | ConvertFrom-Json } catch { throw "Invalid JSON, nothing was changed: $path`n$($_.Exception.Message)" }
  if ($value -isnot [Management.Automation.PSCustomObject]) { throw "Expected a JSON object, nothing was changed: $path" }
  $value
}

# Writes a temp file next to the target, then swaps it in: a crash cannot leave a half-written config.
function Write-Text([string]$path, [string]$text) {
  Assert-KitPath $path
  if (-not $Apply) { return }
  New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
  $tmp = "$path.agsetup-tmp"
  [IO.File]::WriteAllText($tmp, $text, (New-Object Text.UTF8Encoding $false))
  if (Test-Path -LiteralPath $path) { [IO.File]::Replace($tmp, $path, [NullString]::Value) } else { [IO.File]::Move($tmp, $path) }
}
function Write-Json([string]$path, $value) { Write-Text $path ($value | ConvertTo-Json -Depth 100) }

# Assigns in place when the key exists, so the file keeps its key order.
function Set-Prop($obj, [string]$key, $value) {
  if ($obj.PSObject.Properties[$key]) { $obj.$key = $value } else { $obj | Add-Member -NotePropertyName $key -NotePropertyValue $value }
}

function Remove-KitFile([string]$path) {
  Assert-KitPath $path
  if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return }
  Step "remove $path"
  if ($Apply) { [IO.File]::SetAttributes($path, 'Normal'); [IO.File]::Delete($path) }
}
# Only folders carrying our marker file. Directory.Delete removes links inside without following them.
function Remove-KitDir([string]$path) {
  Assert-KitPath $path
  if (-not (Test-Path -LiteralPath "$path\.agsetup")) { return }
  Step "remove $path"
  if ($Apply) { [IO.Directory]::Delete($path, $true) }
}
# Removes the link only, never the skill it points to.
function Remove-KitJunction([string]$path) {
  Assert-KitPath $path -TargetIsLink
  $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
  if (-not $item -or -not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return }
  Step "unlink $path"
  if ($Apply) { [IO.Directory]::Delete($path) }
}
function Remove-KitHooks($keys) {
  $hooks = Read-Json $hooksPath
  $mine = @($keys | Where-Object { $_ -and $hooks -and $hooks.PSObject.Properties[$_] })
  if (-not $mine) { return }
  foreach ($k in $mine) { Step "hooks.json: remove '$k' (other hooks kept)"; $hooks.PSObject.Properties.Remove($k) }
  Write-Json $hooksPath $hooks
}

# Copies every file the kit may change to ~/.gemini/agsetup-backups/<time>-<label>. Links are listed, not followed.
function Backup-Config([string]$label) {
  $dest = "$gemini\agsetup-backups\$(Get-Date -Format 'yyyyMMdd-HHmmss-fff')-$label"
  Assert-KitPath $dest
  New-Item -ItemType Directory -Force $dest | Out-Null
  foreach ($src in $hooksPath, $cliSettings, $manifestPath, "$config\rules", "$config\skills") {
    if (-not (Test-Path -LiteralPath $src)) { continue }
    $target = $dest + $src.Substring($gemini.Length)
    New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
    if (Test-Path -LiteralPath $src -PathType Leaf) { Copy-Item -LiteralPath $src $target; continue }
    New-Item -ItemType Directory -Force $target | Out-Null
    $links = @()
    foreach ($i in Get-ChildItem -LiteralPath $src -Force) {
      if ($i.LinkType) { $links += "$($i.Name) -> $($i.Target)" } else { Copy-Item -LiteralPath $i.FullName $target -Recurse }
    }
    if ($links) { [IO.File]::WriteAllLines("$target\_links.txt", [string[]]$links) }
  }
  Write-Host "Backup: $dest"
}
