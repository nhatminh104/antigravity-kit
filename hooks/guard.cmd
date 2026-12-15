@echo off
rem Antigravity runs hook commands directly; this wrapper starts the Node guard next to it
rem and passes stdin through. Always exits 0 (the JSON on stdout decides).
rem If node is missing the hook fails open: install.ps1 refuses to install without node.
node "%~dp0guard.js"
exit /b 0
