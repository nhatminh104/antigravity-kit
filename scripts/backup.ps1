<#
.SYNOPSIS
  Copies every file this setup may change into ~/.gemini/agsetup-backups/<timestamp>.
  Never deletes anything. Prints the backup folder path.
#>
param([string]$Label = 'manual')
$ErrorActionPreference = 'Stop'
$h = $env:USERPROFILE
$dest = Join-Path "$h\.gemini\agsetup-backups" ((Get-Date -Format 'yyyyMMdd-HHmmss') + "-$Label")
New-Item -ItemType Directory -Force $dest | Out-Null

$items = @(
  "$h\.gemini\config\hooks.json",
  "$h\.gemini\config\mcp_config.json",
  "$h\.gemini\config\config.json",
  "$h\.gemini\config\skills.json",
  "$h\.gemini\config\rules",
  "$h\.gemini\config\skills",
  "$h\.gemini\antigravity-cli\settings.json",
  "$h\.gemini\AGENTS.md",
  "$h\.gemini\GEMINI.md"
)
foreach ($src in $items) {
  if (-not (Test-Path $src)) { continue }
  $rel = $src.Substring($h.Length).TrimStart('\')
  $target = Join-Path $dest $rel
  New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
  $item = Get-Item $src -Force
  if ($item.PSIsContainer) {
    # Record junctions/symlinks instead of following them into their targets.
    New-Item -ItemType Directory -Force $target | Out-Null
    $links = @()
    Get-ChildItem $src -Force | ForEach-Object {
      if ($_.LinkType) { $links += "$($_.Name) -> $($_.Target)" }
      else { Copy-Item $_.FullName (Join-Path $target $_.Name) -Recurse -Force }
    }
    if ($links) { [IO.File]::WriteAllLines((Join-Path $target '_links.txt'), [string[]]$links) }
  } else { Copy-Item $src $target -Force }
}
$dest
