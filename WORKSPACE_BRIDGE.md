# WORKSPACE_BRIDGE.md - Cross-Domain Asset Map (workspace level)

How the toolchains, roots, and file types connect across the whole workspace.
Each project ships its OWN `WORKSPACE_BRIDGE.md` with the concrete signal/pin map;
this file is the global wiring diagram they plug into.

---

## 1. The two roots (deliberately separate)

| Root | Purpose | Source control |
|------|---------|----------------|
| `...\Documents\MATLAB` | MATLAB **userpath**. Holds the thesis projects (`MPC_VAV_Induction`, `Smart_VAV_Drive`), `init_global_project`, `eng_hub`, templates. | Umbrella repo -> `github.com/JonCorps/matworks` |
| `...\Documents\Projects` | **Master root** for all new + multi-software projects. | Its own repo (this folder) |

**Path-link:** `MATLAB\startup.m` adds each `Projects\*\02_Simulation` subtree to
the MATLAB path, so simulation code under `Projects` is callable in MATLAB without
moving the userpath. The thesis projects are never touched.

## 2. Software -> track map

| Software | File types | Lands in |
|----------|-----------|----------|
| MATLAB / Simulink | `.m .slx .mat .mlx` | `02_Simulation/` (+ `.mat` data -> `04_Data/`) |
| Arduino IDE / PlatformIO / ESP-IDF | `.ino .cpp .h platformio.ini` | `01_Firmware/` |
| KiCad 8 | `.kicad_sch .kicad_pcb .kicad_pro` (plain-text S-expressions) | `03_Hardware/Schematics_PCB/` |
| FreeCAD / SOLIDWORKS | `.FCStd .step .SLDPRT .stl` | `03_Hardware/Mechanical_CAD/` |
| Datasheets / measurements | `.pdf(datasheet) .csv .xlsx` | `04_Data/` |
| Reports / writeups | `.md .docx .pdf` | `06_Docs/` |
| Installers | `.exe .msi .msix .zip` | `99_Installers/` (global, gitignored) |

Routing is enforced by `_hub/file_routing.json` + `sort_projects.ps1`.

## 3. Hardware <-> simulation contract (generic)

Physical sensor signals cross into MATLAB as named arrays. The canonical bus for
DLSU mechatronics builds is **I2C on the ESP32-WROOM-32**:

```
ESP32-WROOM-32        I2C bus                Sensor                MATLAB array (02_Simulation)
  GPIO21 (SDA) <--------+----------> MPU6050  @ 0x68 (accel/gyro)   accel_xyz(:,1:3), gyro_xyz
  GPIO22 (SCL) <--------+----------> MLX90614 @ 0x5A (IR temp)      temp_obj_C, temp_amb_C
        GND   <---------+----------> GND (common)
        3V3   <---------+----------> VCC (both sensors)
```

Each project's `WORKSPACE_BRIDGE.md` fills this in with its exact register list,
sample rate, and the simulation variable each stream feeds.
