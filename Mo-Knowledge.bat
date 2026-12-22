@echo off
setlocal
cd /d "%~dp0"
start "Knowledge local server" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve-local.ps1"
timeout /t 2 /nobreak >nul
start "" "http://localhost:8000/"
endlocal
