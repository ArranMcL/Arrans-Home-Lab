@echo off
setlocal

:: Check if already running as Administrator
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

:: Switch to the directory back to where the script was ran
cd /d "%~dp0"

:: Run the PowerShell script with policy Bypass
powershell -NoProfile -ExecutionPolicy Bypass -File ".\createPartition.ps1"
pause