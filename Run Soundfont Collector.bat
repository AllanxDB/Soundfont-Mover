@echo off
title FL Soundfont Collector
cd /d "%~dp0"

echo Starting FL Soundfont Collector...
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Collect-Soundfonts.ps1"

if errorlevel 1 (
    echo.
    echo The collector encountered an error.
    echo Try right-clicking this file and choosing "Run as administrator."
    pause
)
