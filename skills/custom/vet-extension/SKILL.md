---
name: vet-extension
description: Security review of a third-party skill, rule, plugin, hook or MCP server BEFORE it is installed. Use when the user wants to add, install or try any agent extension, or asks "is this safe".
---

# Vet an extension before installing

Goal: decide install / install-a-subset / reject, with evidence. Never install during the review.

## 1. Fetch into quarantine
- Clone or download into a new empty folder outside any workspace and outside `~/.gemini` and `~/.agents`, with hooks off: `git -c core.hooksPath=NUL clone --depth 1 <url> <quarantine>/<name>`.
- Record the exact commit hash (`git rev-parse HEAD`). Never run install scripts, `npm install`, or the project's own code.

## 2. Map what the host would actually load
- Find the manifest for Antigravity: `plugin.json` or `.antigravity-plugin/plugin.json`, `skills/*/SKILL.md`, `rules/`, `mcp_config.json`, `hooks.json`, custom agents.
- List every executable thing that would run: hook commands, MCP `command`/`args`, scripts referenced from SKILL.md. Markdown-only extensions are far lower risk than ones that ship hooks or MCP servers.

## 3. Scan, then read
- Run `scripts/audit.ps1 -Path <quarantine>/<name>` from your antigravity-kit clone (read-only; the install manifest `~/.gemini/agsetup/installed.json` records the clone path under `repo`). It flags hidden Unicode, remote-exec pipes, dynamic exec, credential paths, agent-config writes and injection phrasing.
- Read every file the host loads in full: each SKILL.md body, each rule, each hook script, each MCP server entry. A clean scan is not a pass.
- Look for: instructions to fetch URLs or run downloads, to read secrets or env vars, to edit agent config (`~/.gemini/config`, `.agents/`, `mcp_config.json`, `hooks.json`), to hide actions from the user, or to auto-run without asking; obfuscation (base64, encoded PowerShell, minified blobs); network endpoints; postinstall scripts in `package.json`.
- For MCP servers: who publishes it (official vendor vs. unknown), which tools write or delete, what credentials it needs, whether `enabledTools` can limit it to read-only tools.

## 4. Report
Give a short table: component, what it does, risk (none / low / needs care / reject), evidence (file:line). Then the verdict, the commit to pin, and the smallest subset worth installing. Add the entry to `vetted/SOURCES.md` in the antigravity-kit clone only after the user agrees.
