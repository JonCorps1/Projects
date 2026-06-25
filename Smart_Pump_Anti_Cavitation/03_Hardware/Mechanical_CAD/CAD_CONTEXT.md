# CAD_CONTEXT.md - Smart_Pump_Anti_Cavitation / Mechanical_CAD

**Tool:** FreeCAD (STEP/SOLIDWORKS accepted).  Sensor mount + pump-casing interface.

## For any LLM parsing this folder
FreeCAD stores **parametric features**, not flat geometry:
- `*.FCStd` = ZIP container (Document.xml + shapes); feature tree (sketches, pads,
  constraints) is parameter-driven. Not human-grep-able as text.
- `*.step`/`*.stp`/`*.iges` = neutral B-rep exchange geometry.
- `*.stl`/`*.3mf` = meshes for printing/visualization.
- `*.FCStd1`/`*.FCBak` = autosave/backup (gitignored).

## Design intent
The MPU6050 must be **rigidly coupled to the pump casing** so cavitation-induced
structural vibration transfers faithfully (compliant mounts attenuate the signal).
Keep mount datums aligned with the PCB connector placement in `..\Schematics_PCB`
and the accelerometer axis convention in `..\..\WORKSPACE_BRIDGE.md`.
