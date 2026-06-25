# CAD_CONTEXT.md - {{PROJECT_NAME}} / Mechanical_CAD

**Tool:** FreeCAD (also accepts SOLIDWORKS / STEP).   **For any LLM parsing this folder:**

FreeCAD stores **parametric features**, not plain geometry:
- `*.FCStd` - the model. It is a ZIP container (Document.xml + shape data); the
  feature tree (sketches, pads, constraints) is parametric, so dimensions are
  driven by named parameters, not baked coordinates. Not human-grep-able as text.
- `*.step` / `*.stp` / `*.iges` - neutral exchange geometry (B-rep). Use these to
  hand solids to other tools.
- `*.stl` / `*.3mf` - tessellated meshes for 3D printing / visualization.
- `*.FCStd1`, `*.FCBak` - autosave/backups (transient, gitignored).

Keep mounting datums consistent with the PCB connector placement in
`..\Schematics_PCB` and the pin map in `..\..\WORKSPACE_BRIDGE.md`.
