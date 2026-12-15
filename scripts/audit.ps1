<#
.SYNOPSIS
  Read-only scan of skills / rules / plugins before you trust them.
  Flags hidden Unicode (prompt-injection carrier), executable files,
  network/shell commands, secret access and injection phrasing.
  It never runs or changes anything. A clean result is NOT a guarantee:
  always read flagged files (and SKILL.md bodies) by hand.
.EXAMPLE
  .\scripts\audit.ps1 -Path C:\quarantine\some-repo
#>
param([Parameter(Mandatory)][string[]]$Path)

$ErrorActionPreference = 'Stop'

# Hidden chars: zero-width, bidi overrides, word joiners, BOM mid-file, Unicode Tag block (U+E0000-E007F).
$hidden = '[\u200B-\u200F\u202A-\u202E\u2060-\u206F\u180E]|\uFEFF(?<!^\uFEFF)|\uDB40[\uDC00-\uDC7F]'

$checks = [ordered]@{
  'hidden-unicode' = $hidden
  'remote-exec'    = '(?i)(curl|wget|iwr|irm|Invoke-WebRequest|Invoke-RestMethod)[^\n|]*\|\s*(sh|bash|iex|Invoke-Expression|python|node)'
  'dynamic-exec'   = '(?i)\b(Invoke-Expression|iex\s|eval\(|new Function\(|child_process|execSync|spawnSync|subprocess|os\.system|FromBase64String|atob\()'
  'secrets'        = '(?i)(\.ssh[\\/]|id_rsa|id_ed25519|\.aws[\\/]credentials|\.npmrc|mcp_oauth_tokens|Login Data|Cookies\b)'
  'global-config'  = '(?i)(\.gemini[\\/]config|mcp_config\.json|hooks\.json|settings\.json)'
  'injection'      = '(?i)(ignore (all |any )?(previous|prior|above) instructions|do not (tell|inform|mention)|without (asking|telling)|exfiltrat|webhook\.site|requestbin|ngrok\.io)'
}

$execExt = '.ps1','.psm1','.bat','.cmd','.exe','.dll','.js','.mjs','.cjs','.ts','.py','.sh','.vbs','.jar'
$findings = 0

foreach ($root in $Path) {
  $rootFull = (Resolve-Path $root).Path
  Get-ChildItem $rootFull -Recurse -File -Force |
    Where-Object { $_.FullName -notmatch '\\\.git\\' } |
    ForEach-Object {
      $rel = $_.FullName.Substring($rootFull.Length).TrimStart('\')
      $tags = @()
      if ($execExt -contains $_.Extension.ToLower()) { $tags += 'EXECUTABLE' }
      if ($_.Length -lt 2MB -and $_.Extension -notin '.png','.jpg','.jpeg','.gif','.svg','.ico','.webp') {
        $text = [IO.File]::ReadAllText($_.FullName)
        foreach ($k in $checks.Keys) {
          $m = [regex]::Matches($text, $checks[$k])
          if ($m.Count) {
            $sample = ($m | Select-Object -First 3 | ForEach-Object {
              $v = $_.Value; if ($k -eq 'hidden-unicode') { 'U+{0:X4}' -f [int][char]$v[0] } else { $v } }) -join ' | '
            $tags += "$k x$($m.Count) [$sample]"
          }
        }
      }
      if ($tags) { $findings++; '{0}' -f $rel; $tags | ForEach-Object { "    - $_" } }
    }
}

if ($findings -eq 0) { 'No flags. Still read every SKILL.md / rule body before trusting it.' }
else { "`n$findings file(s) flagged. Read each one by hand; flags can be false positives." }
