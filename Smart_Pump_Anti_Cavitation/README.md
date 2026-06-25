# Smart_Pump_Anti_Cavitation

ESP32-based anti-cavitation pump monitor + controller. Detects cavitation from
casing vibration (MPU6050) and IR temperature (MLX90614) over one I2C bus, and
trims pump speed to preserve NPSH margin. Scaffolded 2026-06-25.

## Layout
| Track | Contents |
|-------|----------|
| `01_Firmware/` | ESP32 / Arduino / PlatformIO sources (I2C sensor loop, controller) |
| `02_Simulation/` | MATLAB + Simulink pump/cavitation model (on the MATLAB path) |
| `03_Hardware/Schematics_PCB/` | KiCad sensor board (see `PCB_CONTEXT.md`) |
| `03_Hardware/Mechanical_CAD/` | FreeCAD sensor mount (see `CAD_CONTEXT.md`) |
| `04_Data/` | datasheets (ESP32, MPU6050, MLX90614), measurements |
| `05_Results/` | plots, figures, reports |
| `06_Docs/` | writeups, references |

## Agent context
`CLAUDE.md` (rules) · `WORKSPACE_BRIDGE.md` (pin<->array map) · `PROMPTS.md` (shared
task buffer) · `STATE.md` (progress).

## Quick start
From the workspace hub (`..\_hub\open_hub.bat`) pick **[2] Open project**, or:
```
code "%~dp0"
```
