# CLAUDE.md - Smart_Pump_Anti_Cavitation

Created 2026-06-25. Inherits `..\CLAUDE.md` (workspace rules); adds project context.

## Domain
Anti-cavitation pump monitor + controller. ESP32 reads casing vibration (MPU6050)
and IR temperature (MLX90614) over one I2C bus, detects cavitation onset, and trims
pump speed (VFD) to preserve NPSH margin. Simulation models the pump/cavitation
dynamics; firmware runs the real-time loop; KiCad/FreeCAD realize the sensor board
and mount. Conceptual sibling of the thesis NMPC digital-twin work.

## Agent roles
- **Claude Code:** firmware (ESP32 I2C), MATLAB/Simulink model, refactors, MCP validation.
- **GitHub Copilot:** inline completion.
- **Gemini:** cavitation/NPSH physics, control-law matrices.
- Shared task buffer: `PROMPTS.md` + `WORKSPACE_BRIDGE.md`.

## Hard constraints
- I2C: SDA=GPIO21, SCL=GPIO22; MPU6050 @0x68, MLX90614 @0x5A (see WORKSPACE_BRIDGE.md).
- ASCII-only `.ps1`/`.bat`; vectorized MATLAB; real fluid parameters (vapor pressure,
  NPSH), no placeholders.
- Non-destructive automation; format on save on.
