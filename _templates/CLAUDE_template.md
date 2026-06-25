# CLAUDE.md - {{PROJECT_NAME}}

Created {{DATE}}. Inherits the workspace rules in `..\CLAUDE.md`; this file adds
project-specific operational context.

## Agent roles (this project)
- **Claude Code:** executor - firmware, simulation, refactors, MATLAB MCP validation.
- **GitHub Copilot:** inline completion in open files.
- **Gemini:** architecture - physics/control matrices, design trade-offs.
- Shared task buffer lives in `PROMPTS.md` + `WORKSPACE_BRIDGE.md`.

## Track map (routing defined in _hub/file_routing.json)
- `01_Firmware/` ESP32 / Arduino / PlatformIO
- `02_Simulation/` MATLAB + Simulink (on the MATLAB path)
- `03_Hardware/Schematics_PCB/` KiCad   ->  see PCB_CONTEXT.md
- `03_Hardware/Mechanical_CAD/` FreeCAD ->  see CAD_CONTEXT.md
- `04_Data/`  `05_Results/`  `06_Docs/`

## Rules
- ASCII-only `.ps1` / `.bat`. Vectorized MATLAB. Real parameters, no placeholders.
- Automation is non-destructive: never overwrite/delete; moves are logged.
- Format on save is on (`.vscode/settings.json`).
