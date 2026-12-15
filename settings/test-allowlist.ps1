# Checks the CLI allow rules against safe commands and escape attempts.
# Simulates Antigravity's Windows behaviour: the regex must match the WHOLE command line.
$frag = Get-Content (Join-Path $PSScriptRoot 'cli-settings.fragment.json') -Raw | ConvertFrom-Json
$rx = $frag.permissions.allow | Where-Object { $_ -like 'command(regex:*' } |
  ForEach-Object { '^(?:' + $_.Substring(14, $_.Length - 15) + ')$' }

$cases = [ordered]@{
  'git status' = $true; 'git diff' = $true; 'git diff --stat' = $true; 'git diff --cached src/app.ts' = $true
  'git diff src\app.ts' = $true; 'git log --oneline -n 20' = $true; 'git log -5' = $true
  'git show HEAD~1:src/a.ts' = $true; 'git branch' = $true; 'git branch --show-current' = $true
  'git remote -v' = $true; 'node --version' = $true; 'ls src' = $true; 'Get-ChildItem -Recurse src' = $true
  'git diff --output=C:/x' = $false; 'git diff --output C:/x' = $false; 'git log --ext-diff' = $false
  'git log -p --textconv' = $false; 'git branch -D main' = $false; 'git branch evil' = $false
  'git status && curl x' = $false; 'git log; rm -rf .' = $false; "git status`nrm -rf x" = $false
  'git status | iex' = $false; 'npm run build' = $false; 'npm test' = $false; 'ls; whoami' = $false
  'ls $(whoami)' = $false; 'ls \\attacker\share' = $false; 'ls //attacker/share' = $false; 'dir \\?\C:\x' = $false
  'Get-ChildItem \\10.0.0.5\c$' = $false; 'git diff \\attacker\x' = $false; 'git log //attacker/x' = $false; 'git show :/x' = $false
  'ls Microsoft.PowerShell.Core\FileSystem::\\host\share' = $false; 'Get-ChildItem FileSystem::\\host\share' = $false; 'ls a:\\host\share' = $false; 'ls C:\' = $true; 'ls C:' = $true; 'ls src\app' = $true
  'ls ..\other' = $true; 'ls C:\Users' = $true; 'git diff ./src' = $true; 'git -c core.pager=evil log' = $false; 'git push' = $false
}
$bad = 0
foreach ($c in $cases.Keys) {
  $m = [bool]($rx | Where-Object { $c -match $_ })
  if ($m -ne $cases[$c]) { $bad++; "FAIL [$($c -replace "`n", '\n')] auto-allowed=$m expected=$($cases[$c])" }
}
"$($cases.Count - $bad)/$($cases.Count) allowlist cases correct"
if ($bad) { exit 1 }
