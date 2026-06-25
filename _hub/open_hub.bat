@echo off
REM ===========================================================================
REM  open_hub.bat  --  One-click launcher for the Projects Engineering Hub.
REM  Double-click this, pin it to the taskbar, or point a shortcut at it.
REM  Thin wrapper: all logic lives in project_hub.ps1 (single source of truth).
REM  ASCII-only by design.
REM ===========================================================================
setlocal
set "HUB=%~dp0project_hub.ps1"
if exist "%HUB%" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%HUB%"
) else (
    echo [open_hub] project_hub.ps1 not found next to this file.
    pause
)
endlocal
