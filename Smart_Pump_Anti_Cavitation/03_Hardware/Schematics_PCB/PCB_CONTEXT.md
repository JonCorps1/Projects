# PCB_CONTEXT.md - Smart_Pump_Anti_Cavitation / Schematics_PCB

**Tool:** KiCad 8.0.  Sensor breakout board: ESP32-WROOM-32 + MPU6050 + MLX90614.

## For any LLM parsing this folder
KiCad files are **plain-text S-expressions** - readable and diff-able:
- `*.kicad_sch` schematic, `*.kicad_pcb` board (both S-expr), `*.kicad_pro` (JSON),
  `*.kicad_sym` / `*.kicad_mod` libraries.
You can read nets, refs, values, and pin assignments directly from the text.

## Required nets (must match WORKSPACE_BRIDGE.md)
- `SDA`  -> ESP32 GPIO21 -> MPU6050 SDA, MLX90614 SDA  (4.7k pull-up to 3V3)
- `SCL`  -> ESP32 GPIO22 -> MPU6050 SCL, MLX90614 SCL  (4.7k pull-up to 3V3)
- `+3V3`, `GND` rails to both sensors.
- MPU6050 AD0 -> GND (sets address 0x68). MLX90614 fixed 0x5A.

Ignore transient files: `*-bak`, `*.kicad_prl`, `fp-info-cache` (gitignored).
