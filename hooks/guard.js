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
// The guard's own files and the global hook registry: an agent must never be able to switch the guard off.
// Also matches Windows 8.3 short names (GEMINI~1, AGSETU~1, HOOKS~1.JSO).
const SELF = String.raw`(\.gemini|gemini~\d+)[\\/]+(agsetup|agsetu~\d+)`;
const HOOKSCFG = String.raw`(\.gemini|gemini~\d+)[\\/]+config[\\/]+(hooks\.json|hooks~\d+\.jso)`;
// Repo git config/hooks can make "harmless" git commands run programs (core.fsmonitor, core.pager, hooks).
const GITCFG = String.raw`(^|[\\/\s"'=:(,\x60])\.git[\\/]+((\.[\\/]+|[^\\/\s]+[\\/]+\.\.[\\/]+)*)(config\b|hooks([\\/]|\b))`;
// git can be pointed at other config from the command line or the environment.
const GIT_INLINE_CFG = /(^|[^\w.-])["']?git(\.exe)?["']?\s([^\n|;&]*\s)?(-c\s*\S|--config-env\b)/i;
const GIT_ENV_CFG = /(GIT_CONFIG_(COUNT|KEY_\w*|VALUE_\w*|PARAMETERS|GLOBAL|SYSTEM|NOSYSTEM)|\bGIT_CONFIG\b|\bGIT_DIR\b|\bGIT_EXEC_PATH\b|\bGIT_SSH(_COMMAND)?\b|\bGIT_EXTERNAL_DIFF\b|\bGIT_PAGER\b)/i;
const GIT_DIR_MENTION = /\.git[\\/]/i;
// Replace the inside of quotes with spaces, keeping the quote marks: "update config" -> "             ".
// A quoted command name ("git") is unwrapped first so it is still recognised.
const unquote = (c) => c.replace(/(["'])(?:[^"']*?[\\/])?(git(\.exe)?)\1/gi, '$2').replace(/"[^"]*"|'[^']*'/g, (m) => m[0] + ' '.repeat(m.length - 2) + m[0]);
// A command that only prints a file (no pipes, redirects or chaining).
const READONLY = /^\s*(type|cat|gc|Get-Content|more|dir|ls|gci|Get-ChildItem|Test-Path|Get-Item|gi)(\s+[^|;&<>\r\n`$(){}@,]*)?$/i;
// Anything under ~/.gemini (Antigravity's own config), also via 8.3 names or a partial wildcard like ".gem*".
const GEMANY = String.raw`(\.gemini|gemini~\d+|\.g[\w~]{0,5}[*?\[])`;
// Ways to hit the guard without spelling its full path: wildcards, changing directory, or acting on a parent folder.
const GEM_WILDCARD = String.raw`(\.gemini|gemini~\d+|\.g[\w~]{0,5})[^\s"';|&]*[*?\[]`;
const DIRCHANGE = /(^|[\s;&|(])(cd|chdir|sl|Set-Location|pushd|Push-Location)\b/i;
const GEM_PARENT = String.raw`(\.gemini|gemini~\d+)([\\/]+config)?[\\/]*(["'\s;|&)]|$)`;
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
  // Defence in depth for self-protection (the SELF check in decide() is the primary rule).
  ['tampering with the guard hook', re(String.raw`(Set-Content|Add-Content|Out-File|Copy-Item|Move-Item|Remove-Item|Rename-Item|New-Item|Clear-Content|Set-Acl|Set-ItemProperty|\bdel\b|\berase\b|\brm\b|\bcp\b|\bmv\b|\bcopy\b|\bmove\b|\bren\b|\battrib\b|\bicacls\b|\btakeown\b|>>?)[^\n]*` + SELF)],
  ['turning off Defender / firewall', re(String.raw`(Set-MpPreference[^\n]*-Disable|Add-MpPreference[^\n]*-Exclusion|netsh\s+advfirewall\s+set[^\n]*off)`)],
];
const ASK_CMD = [
  ['reads a .env file', re(String.raw`\b(cat|type|more|less|head|tail|gc|Get-Content|Select-String|sls|findstr|copy|cp|Copy-Item|scp|curl|base64|printenv|env)\b[^\n]*` + DOTENV)],
  ['changes agent configuration', re(String.raw`(Set-Content|Add-Content|Out-File|Copy-Item|Move-Item|New-Item|\bcp\b|\bmv\b|\bcopy\b|\bmove\b|\bmklink\b|>>?)[^\n]*` + AGENTCFG)],
  ['installs an agent plugin or MCP', re(String.raw`\b(agy|antigravity)\b[^\n]*\b(plugin|plugins|mcp)\s+(install|add|enable)\b`)],
  ['destructive git command', re(String.raw`\bgit\b[^\n]*\b(reset\s+--hard|clean\s+-[a-z]*f|checkout\s+--\s+\.|branch\s+-D|push[^\n]*--delete|filter-branch|reflog\s+expire)`)],
  ['recursive delete', re(String.raw`(\brm\s+-[a-z]*r|Remove-Item\b[^\n]*-Recurse|\b(rd|rmdir)\s+/s|\bdel\s+/[a-z/ ]*s)`)],
  ['global package install', re(String.raw`\b(npm|pnpm|yarn)\s+(i|install|add)\b[^\n]*\s(-g|--global)\b|\bpip3?\s+install\b(?![^\n]*(-r\s|--requirement|-e\s|\.))`)],
  // git config is read-only only when the first action after "config" (and scope flags) is a get/list/show.
  ['changes git config or git hooks', {
    // Quoted text (commit messages, arguments) is blanked first so it can neither trigger nor hide a match.
    test: (raw) => { const c = unquote(raw); return (
      re(String.raw`(^|[^\w.-])git(\.exe)?\s(?:[^\n]*?\s)?config\b(?!\s+((--(global|local|system|worktree)|(--file|-f)\s+\S+)\s+)*(--get(-all|-regexp|-urlmatch)?|--list|-l|--show-origin|--show-scope)(\s+[\w.-]+)?\s*$)`).test(c) ||
      GIT_INLINE_CFG.test(c) || GIT_ENV_CFG.test(c) ||
      (GIT_DIR_MENTION.test(c) && !READONLY.test(c))); },
  }],
  ['changes files under ~/.gemini', { test: (c) => re(GEMANY).test(c) && !READONLY.test(c) }],
  ['changes system settings', re(String.raw`(\breg\s+(add|delete)|Set-ItemProperty\s+[^\n]*HK(LM|CU):|\bschtasks\s+/create|Register-ScheduledTask|\bsetx\b|Set-ExecutionPolicy)`)],
];
const FILE_TOOLS = /^(read_file|view_file|write_file|edit_file|replace_file_content|write_to_file|multi_replace_file_content)$/;
const READ_TOOLS = /^(read_file|view_file)$/;

// Resolve a path the way Windows will: absolute, no "." / "..", 8.3 short names expanded
// (realpath of the longest existing prefix), lower case. Defeats text tricks against regexes.
function realish(p) {
  try {
    let abs = path.resolve(String(p));
    const rest = [];
    while (!fs.existsSync(abs)) {
      const parent = path.dirname(abs);
      if (parent === abs) break;
      rest.unshift(path.basename(abs));
      abs = parent;
    }
    let real = abs;
    try { real = fs.realpathSync.native(abs); } catch {}
    return path.join(real, ...rest).toLowerCase();
  } catch { return ''; }
}
function pathsIn(v, out = []) {
  if (typeof v === 'string') { if (/[\\/]/.test(v) && v.length < 2048) out.push(v); }
  else if (v && typeof v === 'object') for (const x of Object.values(v)) pathsIn(x, out);
  return out;
}
const HOME = require('os').homedir();
const GUARD_DIRS = [__dirname, path.join(HOME, '.gemini', 'agsetup')].map(realish).filter(Boolean);
const HOOKS_FILE = realish(path.join(HOME, '.gemini', 'config', 'hooks.json'));
// A drive root resolves to "c:\" (separator already there), so only add one when missing.
const inside = (p, dir) => p === dir || p.startsWith(dir.endsWith(path.sep) ? dir : dir + path.sep);

// Commands that change or remove what they point at.
const MUTATING = /(Remove-Item|\bri\b|\brm\b|\brmdir\b|\brd\b|\bdel\b|\berase\b|Move-Item|\bmi\b|\bmv\b|\bmove\b|Rename-Item|\brni\b|\bren\b|Set-Acl|\bicacls\b|\btakeown\b|\battrib\b|robocopy|Clear-Content|Set-Content|Add-Content|Out-File|Copy-Item|\bcp\b|\bcopy\b|New-Item|>>?)/i;

// Every non-flag token of a command line (quoted strings kept whole). "-Path:C:\x" keeps its value.
// Bare names count too: run inside ~/.gemini, "rm -r agsetup" names the guard folder.
function pathTokens(cmd) {
  return (cmd.match(/"[^"]*"|'[^']*'|[^\s;|&(){},=]+/g) || [])
    .map((t) => t.replace(/^["']|["']$/g, ''))
    .map((t) => (/^-[\w-]+:./.test(t) ? t.slice(t.indexOf(':') + 1) : t))
    .filter((t) => t && !/^-/.test(t));
}

// Expand ~, $HOME, $env:X, ${env:X}, ${X}, $X and %X% from the real environment.
// ${X} and $X are PowerShell variables, not environment variables: they stay unresolved.
// If the command assigns any variable, nothing is expanded (the real value may differ from the environment).
const ASSIGNS_VARS = /\$(env:)?[\w:{}]+\s*=|\bset\s+\w+=|(Set-Item|New-Item|Set-Variable|sv)\b[^\n]*\b(env:|-Name)|\[Environment\]::SetEnvironmentVariable/i;
function expandVars(t, cmd) {
  if (ASSIGNS_VARS.test(cmd)) return t;
  const env = (name) => { const k = Object.keys(process.env).find((x) => x.toLowerCase() === String(name).toLowerCase()); return k ? process.env[k] : undefined; };
  return t
    .replace(/^~(?=[\\/]|$)/, HOME)
    .replace(/\$\{env:(\w+)\}|\$env:(\w+)|%(\w+)%/gi, (m, a, b, d) => env(a || b || d) ?? m)
    .replace(/\$HOME\b(?!\w)/gi, HOME);
}

// Hard budget for wildcard expansion per decision. Running out means "can't tell": fail closed.
const BUDGET = { readdirs: 300, entries: 50000, ms: 1500 };
class BudgetExceeded extends Error {}
class Unresolved extends Error {}

// Resolve a token to real absolute paths: ~ / $HOME / %USERPROFILE%, provider prefixes (FileSystem::),
// the command's working directory, and wildcards expanded against the real disk.
function expandToken(tok, cwd, budget, cmd) {
  const t = expandVars(tok.replace(/^[\w.]*FileSystem::/i, ''), cmd);
  if (/\$|%\w+%/.test(t)) throw new Unresolved('a path uses a variable the guard cannot resolve');
  const abs = path.resolve(cwd, t);
  if (!/[*?[]/.test(abs)) return [abs];
  const parts = abs.split(/[\\/]+/).filter(Boolean);
  let bases = [parts[0] + path.sep];
  for (const seg of parts.slice(1)) {
    const next = [];
    if (/[*?[]/.test(seg)) {
      let rx;
      try { rx = new RegExp('^' + seg.replace(/[.+^${}()|\\]/g, '\\$&').replace(/\*/g, '.*').replace(/\?/g, '.') + '$', 'i'); }
      catch { rx = /.*/; }
      for (const b of bases) {
        if (++budget.readdirs > BUDGET.readdirs || Date.now() > budget.deadline) throw new BudgetExceeded('wildcard expansion too large');
        let entries = [];
        try { entries = fs.readdirSync(b); } catch {}
        budget.entries += entries.length;
        if (budget.entries > BUDGET.entries) throw new BudgetExceeded('wildcard expansion too large');
        for (const e of entries) if (rx.test(e)) next.push(path.join(b, e));
      }
    } else for (const b of bases) next.push(path.join(b, seg));
    bases = next;
    if (!bases.length) break;
  }
  return bases;
}

function decide(input) {
  const tool = String(input?.toolCall?.name || '');
  const args = input?.toolCall?.args || {};
  if (tool === 'run_command') {
    const cmd = String(args.CommandLine || '');
    // Self-protection: anything but plainly printing a file is refused, whatever the verb.
    if (re(SELF).test(cmd) && !READONLY.test(cmd)) return ['deny', 'touches the guard hook', cmd];
    if (re(HOOKSCFG).test(cmd) && !READONLY.test(cmd)) return ['deny', 'changes the global hooks.json', cmd];
    if (!READONLY.test(cmd)) {
      const cwd = String(args.Cwd || input?.cwd || process.cwd());
      const mut = MUTATING.test(cmd);
      const rcwd = realish(cwd);
      if (mut && GUARD_DIRS.some((d) => inside(rcwd, d))) return ['deny', 'mutating command run inside the guard folder', cmd];
      const budget = { readdirs: 0, entries: 0, deadline: Date.now() + BUDGET.ms };
      // Check every token; collect "can't tell" outcomes instead of stopping, then apply the strictest.
      const tokens = pathTokens(cmd);
      if (tokens.length > 200) return [mut ? 'deny' : 'force_ask', 'too many arguments to verify', cmd];
      const resolved = [];
      let unsure = null;
      for (const tok of tokens) {
        try { resolved.push(...expandToken(tok, cwd, budget, cmd)); }
        catch (e) {
          if (e instanceof BudgetExceeded) return [mut ? 'deny' : 'force_ask', `cannot verify paths (${e.message})`, cmd];
          if (e instanceof Unresolved) { if (mut || /[\\/]/.test(tok)) unsure = e.message; continue; }
          throw e;
        }
      }
      for (const p of resolved.map(realish).filter(Boolean)) {
        if (GUARD_DIRS.some((d) => inside(p, d)) || p === HOOKS_FILE) return ['deny', 'resolves to the guard hook or the global hooks.json', cmd];
        if (mut && (GUARD_DIRS.some((d) => inside(d, p)) || inside(HOOKS_FILE, p))) return ['deny', 'acts on a folder that contains the guard hook', cmd];
      }
      if (unsure) return ['force_ask', unsure, cmd];
    }
    if (re(GEMANY).test(cmd) && !READONLY.test(cmd)) {
      if (re(GEM_WILDCARD).test(cmd)) return ['deny', 'wildcard on the Antigravity config folder', cmd];
      if (DIRCHANGE.test(cmd)) return ['deny', 'changes directory into the Antigravity config folder', cmd];
      if (re(GEM_PARENT).test(cmd)) return ['deny', 'acts on the Antigravity config folder itself', cmd];
    }
    for (const [why, rx] of DENY_CMD) if (rx.test(cmd)) return ['deny', why, cmd];
    for (const [why, rx] of ASK_CMD) if (rx.test(cmd)) return ['force_ask', why, cmd];
  } else if (FILE_TOOLS.test(tool)) {
    const s = JSON.stringify(args);
    if (re(SECRET).test(s)) return ['deny', `credential file via ${tool}`, s];
    if (!READ_TOOLS.test(tool)) {
      const real = pathsIn(args).map(realish);
      if (re(SELF).test(s) || real.some((p) => GUARD_DIRS.some((d) => inside(p, d)))) return ['deny', `guard hook edit via ${tool}`, s];
      if (re(HOOKSCFG).test(s) || real.some((p) => p === HOOKS_FILE)) return ['deny', `global hooks.json edit via ${tool}`, s];
      if (re(GITCFG).test(s) || real.some((p) => /[\\/]\.git[\\/](config$|hooks[\\/])/.test(p))) return ['force_ask', `git config/hooks edit via ${tool}`, s];
    }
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
