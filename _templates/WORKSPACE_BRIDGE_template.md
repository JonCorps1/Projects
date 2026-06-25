# WORKSPACE_BRIDGE.md - {{PROJECT_NAME}}

Concrete map linking firmware pins, hardware nets, and simulation arrays for this
project. Fill in the register list and sample rates as the design firms up.

## I2C sensor bus (ESP32-WROOM-32 default)

```
ESP32 pin        net        sensor                 MATLAB array (02_Simulation)
  GPIO21 (SDA) <----+----> MPU6050  @ 0x68         accel_xyz, gyro_xyz
  GPIO22 (SCL) <----+----> MLX90614 @ 0x5A         temp_obj_C, temp_amb_C
     GND       <----+----> GND (common)
     3V3       <----+----> VCC
```

## Signal contract

| Physical signal | Sensor / register | Firmware var (01_Firmware) | Sim array (02_Simulation) | Units |
|-----------------|-------------------|----------------------------|---------------------------|-------|
| (add rows)      |                   |                            |                           |       |

## Notes
- KiCad nets in `03_Hardware/Schematics_PCB` must match the pin names above.
- Keep the FreeCAD sensor-mount datums (`03_Hardware/Mechanical_CAD`) consistent
  with the PCB connector placement.
