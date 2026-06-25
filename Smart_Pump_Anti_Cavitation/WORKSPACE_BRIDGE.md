# WORKSPACE_BRIDGE.md - Smart_Pump_Anti_Cavitation

Cross-domain asset map linking the **firmware pins**, **hardware nets**, and
**simulation arrays** for the anti-cavitation pump monitor/controller.
Created 2026-06-25.

---

## 1. Sensing concept (why these parts)

Cavitation = local vapor-bubble formation/collapse when static pressure drops below
the fluid vapor pressure (NPSH_available < NPSH_required). Its measurable signatures:

| Signature | Sensor | Bus |
|-----------|--------|-----|
| Broadband **casing vibration** rise (bubble collapse shocks) | MPU6050 accel | I2C |
| **Shaft wobble** / imbalance from uneven loading | MPU6050 gyro | I2C |
| **Casing/fluid temperature** drift | MLX90614 IR | I2C |

Controller (ESP32-WROOM-32) reads all three over one I2C bus and trims pump speed
(VFD duty) to keep an NPSH margin - the same closed-loop idea as the thesis NMPC work.

## 2. I2C wiring (single bus)

```
ESP32-WROOM-32        net            device                 addr     MATLAB array (02_Simulation)
  GPIO21 (SDA) <--------+----------> MPU6050  accel/gyro     0x68     vib_xyz, gyro_xyz
  GPIO22 (SCL) <--------+----------> MLX90614 IR thermometer 0x5A     temp_obj_C, temp_amb_C
        GND   <---------+----------> GND (common)
        3V3   <---------+----------> VCC (both; MLX90614 is 3V3 part)
```
Pull-ups: 4.7k on SDA and SCL to 3V3 (MLX90614 SMBus-style bus).

## 3. Signal contract (firmware <-> simulation)

| Physical signal | Sensor register | Firmware var (01_Firmware) | Sim array (02_Simulation) | Units | Rate |
|-----------------|-----------------|----------------------------|---------------------------|-------|------|
| Casing vibration X/Y/Z | MPU6050 ACCEL_*OUT @0x3B, FS +/-8g | accel_g[3] | vib_xyz(:,1:3) | g | 1 kHz |
| Shaft angular rate | MPU6050 GYRO_*OUT @0x43 | gyro_dps[3] | gyro_xyz(:,1:3) | deg/s | 1 kHz |
| Fluid/casing temp | MLX90614 T_obj RAM 0x07 | t_obj_C | temp_obj_C | degC | 4 Hz |
| Ambient temp | MLX90614 T_amb RAM 0x06 | t_amb_C | temp_amb_C | degC | 4 Hz |
| Pump speed command | ESP32 LEDC PWM -> VFD | duty_pct | omega_cmd | %  /  rad/s | 100 Hz |

**Derived feature:** `cavitation_index = movrms(vib_xyz, win) ./ vib_baseline` with a
temperature-rise gate. Crossing threshold -> controller lowers `omega_cmd`.

## 4. Engineering caveats (be honest)
- MPU6050 accel ODR maxes near 1 kHz (DLPF-limited); Nyquist ~500 Hz. This captures
  the **low-frequency structural** vibration cavitation induces. True acoustic
  cavitation emission (kHz-MHz) would need a piezo/hydrophone - flag if the model
  assumes that band.
- KiCad net names in `03_Hardware/Schematics_PCB` MUST match SDA=GPIO21 / SCL=GPIO22.
- FreeCAD sensor-mount datums (`03_Hardware/Mechanical_CAD`) must align with the PCB
  connector + the pump casing accelerometer location (vibration coupling matters).
