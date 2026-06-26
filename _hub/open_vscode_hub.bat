@echo off
REM ===========================================================================
REM  open_vscode_hub.bat  --  One-click launcher for the VS Code project hub.
REM  Double-click this (or pin it) to choose which project to open in VS Code,
REM  instead of force-loading every folder via Master_Brain.code-workspace.
REM  Thin wrapper: all logic lives in vscode_hub.ps1 (single source of truth).
REM  ASCII-only by design.
REM ===========================================================================
setlocal
set "HUB=%~dp0vscode_hub.ps1"
if exist "%HUB%" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%HUB%"
) else (
    echo [open_vscode_hub] vscode_hub.ps1 not found next to this file.
)
echo.
pause
endlocal
