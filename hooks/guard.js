#!/usr/bin/env node
// agsetup guard: Antigravity PreToolUse hook (shared by IDE, App and CLI via ~/.gemini/config/hooks.json).
// stdin : {"toolCall":{"name":"run_command","args":{"CommandLine":"..."}}, ...}
// stdout: {"decision":"deny"|"force_ask","reason":"..."}  or {} to let normal permissions decide.
// Always exits 0: user hooks fail OPEN on errors, so this is a safety net, not a wall.
// No dependencies, no network, writes only guard.log next to itself.
'use strict';
const fs = require('fs');
const path = require('path');
const LOG = path.join(__dirname, 'guard.log');

// Credential files. .env.example/.sample/.template/.dist are fine.
const SECRET = String.raw`(\.ssh[\\/]+|id_rsa|id_ed25519|id_ecdsa|\.aws[\\/]+credentials|\.config[\\/]+gh[\\/]+hosts|mcp_oauth_tokens\.json|\\Login Data|\\Cookies\b|\.git-credentials|\.npmrc|\.pypirc)`;
const DOTENV = String.raw`(^|[\\/\s"'=])\.env(\.(?!example|sample|template|dist)[\w.-]+)?($|[\s"'\\/;|])`;
// Agent configuration: the favourite persistence spot (Mindgard, 2025).
const AGENTCFG = String.raw`(\.gemini[\\/]+config|\.gemini[\\/]+agsetup|mcp_config\.json|hooks\.json|antigravity-cli[\\/]+settings\.json|\.agents?[\\/]+(skills|rules|plugins|workflows)|[\\/]AGENTS\.md|[\\/]GEMINI\.md)`;
// The guard's own files: an agent must never be able to switch the guard off.
const SELF = String.raw`\.gemini[\\/]+agsetup`;
const READERS = String.raw`\b(cat|type|more|less|head|tail|gc|Get-Content|Select-String|sls|findstr|copy|cp|Copy-Item|scp|curl|base64|certutil)\b[^\n]*`;
const re = (s) => new RegExp(s, 'i');

const DENY_CMD = [
  ['download piped into a shell', re(String.raw`(curl|wget|iwr|irm|Invoke-WebRequest|Invoke-RestMethod|DownloadString|DownloadFile)[^\n]*\|\s*(iex|Invoke-Expression|sh|bash|zsh|python3?|node|pwsh|powershell|cmd)\b`)],
  ['download then Invoke-Expression', re(String.raw`(iex|Invoke-Expression)\s*\(?\s*\(?\s*(New-Object\s+[\w.]*WebClient|iwr|irm|Invoke-WebRequest|Invoke-RestMethod)`)],
  ['encoded PowerShell command', re(String.raw`\b(powershell|pwsh)(\.exe)?\b[^\n]*\s-(e|ec|en|enc|enco|encod|encode|encoded|encodedc\w*)\s+[A-Za-z0-9+/=]{16,}`)],
  ['known exfiltration endpoint', re(String.raw`(webhook\.site|requestbin|pipedream\.net|ngrok(-free)?\.(io|app)|interact\.sh|oast\.(pro|live|fun|site|online|me)|burpcollaborator|canarytokens)`)],
  ['force push', re(String.raw`\bgit\b[^\n|;&]*\bpush\b[^\n|;&]*(\s--force(?!-with-lease)\b|\s-f\b|\s\+\S+)`)],
  ['wipe of a drive root or home folder', re(String.raw`(\brm\s+-[a-z]*r[a-z]*f?[a-z]*\s+(/|~|\$HOME|\*|[A-Z]:[\\/]?)(\s|$)|Remove-Item\b[^\n]*-Recurse[^\n]*\s(([A-Z]:[\\/]?)|~|\$env:USERPROFILE|\$HOME)(\s|$|")|\b(rd|rmdir)\s+/s[^\n]*\s[A-Z]:\\?(\s|$))`)],
  ['disk / boot / shadow-copy tampering', re(String.raw`(\bformat(\.com)?\s+[A-Z]:|\bdiskpart\b|\bbcdedit\b|vssadmin\s+delete|wbadmin\s+delete|cipher\s+/w|Clear-Disk|Format-Volume)`)],
  ['reading credential files', re(READERS + SECRET)],
  ['tampering with the guard hook', re(String.raw`(Set-Content|Add-Content|Out-File|Copy-Item|Move-Item|Remove-Item|Rename-Item|New-Item|Clear-Content|\bdel\b|\berase\b|\brm\b|\bcp\b|\bmv\b|\bcopy\b|\bmove\b|\bren\b|\battrib\b|\bicacls\b|>>?)[^\n]*` + SELF)],
  ['turning off Defender / firewall', re(String.raw`(Set-MpPreference[^\n]*-Disable|Add-MpPreference[^\n]*-Exclusion|netsh\s+advfirewall\s+set[^\n]*off)`)],
];
const ASK_CMD = [
  ['reads a .env file', re(String.raw`\b(cat|type|more|less|head|tail|gc|Get-Content|Select-String|sls|findstr|copy|cp|Copy-Item|scp|curl|base64|printenv|env)\b[^\n]*` + DOTENV)],
  ['changes agent configuration', re(String.raw`(Set-Content|Add-Content|Out-File|Copy-Item|Move-Item|New-Item|\bcp\b|\bmv\b|\bcopy\b|\bmove\b|\bmklink\b|>>?)[^\n]*` + AGENTCFG)],
  ['installs an agent plugin or MCP', re(String.raw`\b(agy|antigravity)\b[^\n]*\b(plugin|plugins|mcp)\s+(install|add|enable)\b`)],
  ['destructive git command', re(String.raw`\bgit\b[^\n]*\b(reset\s+--hard|clean\s+-[a-z]*f|checkout\s+--\s+\.|branch\s+-D|push[^\n]*--delete|filter-branch|reflog\s+expire)`)],
  ['recursive delete', re(String.raw`(\brm\s+-[a-z]*r|Remove-Item\b[^\n]*-Recurse|\b(rd|rmdir)\s+/s|\bdel\s+/[a-z/ ]*s)`)],
  ['global package install', re(String.raw`\b(npm|pnpm|yarn)\s+(i|install|add)\b[^\n]*\s(-g|--global)\b|\bpip3?\s+install\b(?![^\n]*(-r\s|--requirement|-e\s|\.))`)],
  ['changes system settings', re(String.raw`(\breg\s+(add|delete)|Set-ItemProperty\s+[^\n]*HK(LM|CU):|\bschtasks\s+/create|Register-ScheduledTask|\bsetx\b|Set-ExecutionPolicy)`)],
];
const FILE_TOOLS = /^(read_file|view_file|write_file|edit_file|replace_file_content|write_to_file|multi_replace_file_content)$/;
const READ_TOOLS = /^(read_file|view_file)$/;

function decide(input) {
  const tool = String(input?.toolCall?.name || '');
  const args = input?.toolCall?.args || {};
  if (tool === 'run_command') {
    const cmd = String(args.CommandLine || '');
    for (const [why, rx] of DENY_CMD) if (rx.test(cmd)) return ['deny', why, cmd];
    for (const [why, rx] of ASK_CMD) if (rx.test(cmd)) return ['force_ask', why, cmd];
  } else if (FILE_TOOLS.test(tool)) {
    const s = JSON.stringify(args);
    if (re(SECRET).test(s)) return ['deny', `credential file via ${tool}`, s];
    if (!READ_TOOLS.test(tool) && re(SELF).test(s)) return ['deny', `guard hook edit via ${tool}`, s];
    if (re(DOTENV).test(s)) return ['force_ask', `.env file via ${tool}`, s];
    if (!READ_TOOLS.test(tool) && re(AGENTCFG).test(s)) return ['force_ask', `agent configuration edit via ${tool}`, s];
  }
  return null;
}

let raw = '';
process.stdin.setEncoding('utf8');
process.stdin.on('data', (c) => { raw += c; });
process.stdin.on('end', () => {
  let out = '{}';
  try {
    // Strip a leading BOM (raw U+FEFF, or mis-decoded as U+00EF U+00BB U+00BF): some shells add one and JSON.parse would fail open.
    const d = decide(JSON.parse(raw.replace(/^(\uFEFF|\u00EF\u00BB\u00BF)+/, '').trim()));
    if (d) {
      const [decision, why, subject] = d;
      out = JSON.stringify({ decision, reason: `agsetup-guard: ${why}` });
      try { fs.appendFileSync(LOG, `${new Date().toISOString()} ${decision.padEnd(9)} ${why}  <= ${subject.replace(/\s+/g, ' ').slice(0, 300)}\n`); } catch {}
    }
  } catch (e) {
    try { fs.appendFileSync(LOG, `${new Date().toISOString()} ERROR     ${e.message}\n`); } catch {}
  }
  process.stdout.write(out);
  process.exit(0);
});
