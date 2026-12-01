@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve-web.ps1" %*
exit /b %errorlevel%
