<#
.SYNOPSIS
  Read-only estimate of the standing context cost of your Antigravity setup.
  Antigravity counts each skill's name + path + description against a shared
  20,000-token customization budget (skills, subagents, workflows, MCP tools),
  and always-on rules against a separate 20,000-token rules budget.
  Estimate = characters / 4. Good enough to compare before/after, not exact.
.EXAMPLE
  .\scripts\measure.ps1                      # global dirs only
  .\scripts\measure.ps1 -Workspace D:\Project\my-app
#>
param([string]$Workspace)

$h = $env:USERPROFILE
function Get-Tok([string]$s) { [math]::Ceiling($s.Length / 4) }

$skillDirs = @(
  "$h\.gemini\config\skills",          # App + CLI + IDE (global)
  "$h\.agents\skills",                 # App + CLI only (NOT IDE)
  "$h\.gemini\antigravity\skills",     # IDE legacy
  "$h\.gemini\antigravity-cli\skills", # CLI only
  "$h\.gemini\skills"                  # CLI only
)
if ($Workspace) { $skillDirs += "$Workspace\.agents\skills" }

$rows = @(); $seen = @{}
foreach ($d in $skillDirs) {
  if (-not (Test-Path $d)) { continue }
  Get-ChildItem $d -Directory | ForEach-Object {
    $f = Join-Path $_.FullName 'SKILL.md'
    if (-not (Test-Path $f)) { return }
    $t = [IO.File]::ReadAllText($f)
    $fm = [regex]::Match($t, '(?s)^\uFEFF?---\s*(.*?)\r?\n---').Groups[1].Value
    $desc = [regex]::Match($fm, '(?s)description:\s*>?-?\s*(.*?)(\r?\n[A-Za-z_-]+:|$)').Groups[1].Value -replace '\s+', ' '
    $dup = $seen.ContainsKey($_.Name); $seen[$_.Name] = $true
    $rows += [pscustomobject]@{
      Skill = $_.Name; Dir = $d.Replace($h, '~'); DescChars = $desc.Length
      Tokens = Get-Tok ($_.Name + $f + $desc)
      BodyKB = [math]::Round($t.Length / 1KB, 1); Duplicate = $dup
    }
  }
}

'== Skills (standing cost = name + path + description)'
$rows | Sort-Object Tokens -Descending | Format-Table -AutoSize | Out-String -Width 220
# On a name clash Antigravity loads one copy (~/.gemini/config/skills wins), so count each name once.
$skillTok = ($rows | Where-Object { -not $_.Duplicate } | Measure-Object Tokens -Sum).Sum
$dups = @($rows | Where-Object Duplicate)
"Skills total: ~$skillTok tokens of the 20,000 customization budget ($($rows.Count - $dups.Count) unique skills; $($dups.Count) same-name copies not counted, e.g. IDE junctions)"
if (@($rows | Where-Object { $_.BodyKB -gt 23.4 })) { 'WARNING: a SKILL.md exceeds the 24 KB preload limit and will be truncated.' }

'', '== Always-on rules'
$ruleFiles = @("$h\.gemini\AGENTS.md", "$h\.gemini\GEMINI.md", "$h\.gemini\config\AGENTS.md", "$h\.gemini\config\GEMINI.md")
$ruleFiles += @(Get-ChildItem "$h\.gemini\config\rules" -Filter *.md -ErrorAction SilentlyContinue).FullName
if ($Workspace) {
  $ruleFiles += "$Workspace\AGENTS.md", "$Workspace\GEMINI.md", "$Workspace\.agents\AGENTS.md"
  $ruleFiles += @(Get-ChildItem "$Workspace\.agents\rules" -Filter *.md -ErrorAction SilentlyContinue).FullName
}
$ruleTok = 0
foreach ($f in $ruleFiles | Where-Object { $_ -and (Test-Path $_) }) {
  $t = [IO.File]::ReadAllText($f)
  $always = ($f -match 'AGENTS\.md$|GEMINI\.md$') -or ($t -match 'trigger:\s*always_on')
  $tok = Get-Tok $t
  if ($always) { $ruleTok += $tok }
  '{0,-60} ~{1,5} tok  {2}' -f $f.Replace($h, '~'), $tok, $(if ($always) { 'always-on' } else { 'on demand' })
  if ($t.Length -gt 12000) { "    WARNING: over 12,000 chars" }
}
"Always-on rules: ~$ruleTok tokens of the 20,000 rules budget"

'', '== MCP servers (tool schemas also count against the customization budget)'
$mcpFiles = @("$h\.gemini\config\mcp_config.json")
if ($Workspace) { $mcpFiles += "$Workspace\.agents\mcp_config.json" }
foreach ($f in $mcpFiles | Where-Object { Test-Path $_ }) {
  $raw = Get-Content $f -Raw
  if (-not $raw -or -not $raw.Trim()) { "$($f.Replace($h,'~')): empty"; continue }
  $j = $raw | ConvertFrom-Json
  foreach ($p in $j.mcpServers.PSObject.Properties) {
    $state = if ($p.Value.disabled) { 'disabled' } else { 'ENABLED' }
    $scope = if ($p.Value.enabledTools) { "enabledTools=$($p.Value.enabledTools.Count)" } else { 'all tools' }
    '{0,-24} {1,-9} {2}' -f $p.Name, $state, $scope
  }
}
'Tip: run `agy mcp list` and keep only the servers this project needs; prefer enabledTools allowlists.'
