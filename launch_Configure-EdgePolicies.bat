@echo off
setlocal

set "PS_SCRIPT_NAME=Configure-EdgePolicies.ps1"
set "SCRIPT_DIR=%~dp0"
set "PS_SCRIPT=%SCRIPT_DIR%%PS_SCRIPT_NAME%"

if not exist "%PS_SCRIPT%" (
    echo Could not find "%PS_SCRIPT%". Please redownload repository from https://github.com/topaz8/windows-edge-policies.
    pause
    exit /b 1
)

:: This will launch Configure-EdgePolicies.ps1 as Administrator
powershell.exe -NoProfile -Command "Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -NoExit -Command Set-Location -LiteralPath ''%SCRIPT_DIR%''; & ''%PS_SCRIPT%'''"

if errorlevel 1 (
    echo.
    echo Failed to launch elevated PowerShell. Did you choose "No" at the UAC prompt?
    pause
    exit /b 1
)

endlocal
