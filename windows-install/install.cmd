@echo off
setlocal

:: Check if already running as Administrator using 'net session'
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

:: Switch to the directory where this .cmd script is supposed to live
cd /d "%~dp0"

:: Run the PowerShell script with policy bypassed for this process only
powershell -NoProfile -ExecutionPolicy Bypass -File ".\createPartition.ps1"
pause