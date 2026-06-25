# {{PROJECT_NAME}}

Created {{DATE}}. Scaffolded by the Projects Engineering Hub.

## Layout
| Track | Contents |
|-------|----------|
| `01_Firmware/` | ESP32 / Arduino / PlatformIO sources |
| `02_Simulation/` | MATLAB + Simulink models (on the MATLAB path) |
| `03_Hardware/Schematics_PCB/` | KiCad schematic + PCB (see `PCB_CONTEXT.md`) |
| `03_Hardware/Mechanical_CAD/` | FreeCAD / SOLIDWORKS geometry (see `CAD_CONTEXT.md`) |
| `04_Data/` | datasheets, lookup tables, measurements |
| `05_Results/` | plots, figures, exported reports |
| `06_Docs/` | writeups, references |

## Working with agents
- `CLAUDE.md` - operational rules for Claude Code.
- `WORKSPACE_BRIDGE.md` - hardware <-> simulation signal map.
- `PROMPTS.md` - shared task buffer (written by the hub's "Compose a shared AI prompt").
- `STATE.md` - live progress ledger.

## Quick start
Open the workspace hub (`_hub\open_hub.bat`) and pick **[2] Open project**, or:
```
code "<this folder>"
```
