# PCB_CONTEXT.md - {{PROJECT_NAME}} / Schematics_PCB

**Tool:** KiCad 8.0.   **For any LLM parsing this folder:**

KiCad design files are **plain-text S-expressions** - readable and diff-able:
- `*.kicad_sch` - schematic (S-expression). Safe to read/grep for nets, refs, values.
- `*.kicad_pcb` - board layout (S-expression). Contains footprints, tracks, zones.
- `*.kicad_pro` - project settings (JSON).
- `*.kicad_sym` / `*.kicad_mod` - symbol / footprint libraries.

You CAN read net names, component values, and pin assignments directly from the
text. Keep net names consistent with `..\..\WORKSPACE_BRIDGE.md` (e.g. SDA=GPIO21,
SCL=GPIO22). Ignore `*-bak`, `*.kicad_prl`, `fp-info-cache` (transient, gitignored).
