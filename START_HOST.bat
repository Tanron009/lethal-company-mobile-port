@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0START_HOST.ps1"
timeout /t 6 >nul
