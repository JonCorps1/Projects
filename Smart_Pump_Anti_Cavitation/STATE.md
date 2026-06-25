# STATE.md - Smart_Pump_Anti_Cavitation

**Created:** 2026-06-25  ·  **Status:** Phase 0 - scaffolded

## Phase 0 - Setup  -  [COMPLETE]
- [x] Scaffolded under the Projects master root with full multi-software tracks.
- [x] Hardware datasheets available in `04_Data/` (ESP32-WROOM-32, MPU6050, MLX90614).
- [x] Signal contract drafted in `WORKSPACE_BRIDGE.md` (I2C SDA=21 / SCL=22).

## Phase 1 - Design  -  [PENDING]
- [ ] `01_Firmware/`: ESP32 I2C driver for MPU6050 + MLX90614; cavitation_index feature.
- [ ] `02_Simulation/`: pump + cavitation model (NPSH, sigma cavitation number); controller.
- [ ] `03_Hardware/Schematics_PCB/`: KiCad sensor board (nets match pin map).
- [ ] `03_Hardware/Mechanical_CAD/`: FreeCAD sensor mount on pump casing.

## Phase 2 - Integration & Validation  -  [PENDING]
- [ ] Firmware <-> simulation co-validation of the cavitation detector.
