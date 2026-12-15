@echo off
rem Antigravity runs hook commands directly; this wrapper starts the Node guard next to it
rem and passes stdin through. Always exits 0 (the JSON on stdout decides).
rem The hook runs with the workspace as current directory: never let cmd pick up a
rem node.exe planted in a repo. install.ps1 replaces "node" below with the absolute path.
setlocal
set "NoDefaultCurrentDirectoryInExePath=1"
set "AGSETUP_NODE=node"
"%AGSETUP_NODE%" "%~dp0guard.js"
exit /b 0
