# CLAUDE.md - Projects Workspace Operational Guide

**Master root:** `...\OneDrive - De La Salle University - Manila\Documents\Projects`
**Owner:** Jon Aron A. Corpuz (DLSU - Manila)
**Governs:** every project under this root. Per-project `CLAUDE.md` files refine
these rules locally; this file is the global default.

---

## 1. Multi-agent roles (who does what)

| Agent | Role | Operates on |
|-------|------|-------------|
| **Claude Code (CLI)** | Autonomous executor: scaffolding, deep refactors, MATLAB MCP validation, file/Git automation, running the `_hub` scripts. | Whole tree, terminal, MATLAB MCP. |
| **GitHub Copilot** | Inline micro-completions inside the files Claude/you open. Activates ~3 days from setup. | The active editor buffer. |
| **Gemini Pro (Edu)** | High-level architect: physical + fluid-dynamic system matrices, control-law derivations, design trade-offs. | Pasted context / shared `.md` files. |

> **Reality note.** No vendor API lets these three agents talk to each other
> autonomously. The working pattern is a **shared context buffer**: the canonical
> task + state live in `CLAUDE.md`, `WORKSPACE_BRIDGE.md`, and `PROMPTS.md`, and
> every agent reads them. `_hub` option **[5] Compose a shared AI prompt** writes
> one task into all three so they stay in lockstep.

---

## 2. Canonical project taxonomy (every project)

```
<Project>/
  01_Firmware/                ESP32 / Arduino / PlatformIO sources (.ino .cpp .h)
  02_Simulation/              MATLAB + Simulink (.m .slx .mat) - on the MATLAB path
  03_Hardware/
    Schematics_PCB/           KiCad (.kicad_sch .kicad_pcb) - plain-text S-expr  -> PCB_CONTEXT.md
    Mechanical_CAD/           FreeCAD / SOLIDWORKS (.FCStd .step .SLDPRT)         -> CAD_CONTEXT.md
  04_Data/                    datasheets, lookup tables, measurements (.mat .csv .pdf)
  05_Results/                 plots, figures, exported reports (.png .fig .mp4)
  06_Docs/                    writeups, references (.md .docx .pdf)
  CLAUDE.md  STATE.md  WORKSPACE_BRIDGE.md  README.md  PROMPTS.md
```

The track <-> file-type mapping is defined **once** in `_hub/file_routing.json`.
Do not hard-code routing anywhere else.

**Two shared, non-project folders (do not confuse them):**

| Folder | Purpose | Filled by |
|--------|---------|-----------|
| `Shared_Libraries_&_Tools/` | Global **tool/config assets** shared by every project: `SOLIDWORKS/`, `Arduino/`, `PlatformIO/`, `LTspice/`. | Migration + sorter `globalTracks`/`globalKeywords` (always wins over a project, like installers). |
| `_Library/` | Auto-filed **code/doc snippets** with the project taxonomy (`01_Firmware`..`06_Docs`); the sorter's default destination when no `-Project` is given. | Sorter (default bucket). |

---

## 3. The `_hub` control center

`_hub/` is the automation brain (skipped by the sorter and ignored by MATLAB):

| File | Purpose |
|------|---------|
| `project_hub.ps1` | The cockpit menu ("your agents, standing by"). Launch via `open_hub.bat`. |
| `new_project.ps1` | Generalized scaffolder: `-Name X` builds the full taxonomy + renders templates. Never overwrites. |
| `sort_projects.ps1` | Safe sorter. **DRY-RUN by default**; `-Apply` to move; never overwrites/deletes; logs every action. |
| `file_routing.json` | Single source of truth for file-type -> track routing. |
| `sync_workstation.ps1` | **Cross-device two-way sync**: commit local -> `pull --rebase --autostash` (incorporates the other device) -> push. Aborts safely on conflict (never a broken repo). `-Quiet` for background. Logged. |
| `install_hub_tasks.ps1` | Registers `Projects_Workstation_Sync` (every 10 min + logon) and, with `-WithSorter`, the hourly silent auto-sort. Auto-removes the legacy `Projects_GitHub_Mirror` task. |
| `.git/hooks/post-commit` | Instant propagation: push-only (never commits -> no loop) so a commit on one device is on GitHub immediately. |
| `_templates/` | Template pack rendered by `new_project.ps1`. |

---

## 4. Coding + formatting rules

- **Scripts ( `.ps1` / `.bat` ):** ASCII-only. Windows PowerShell 5.1 misreads
  non-ASCII bytes (em-dash, smart quotes) as string delimiters -> the recurring
  *"the term ... is not recognized"* parse error. Keep them out.
- **MATLAB:** modular, vectorized functions over monolithic scripts; code-first
  (programmatic) Simulink; real parameters, no placeholders (principal-engineer rigor).
- **Paths:** every script derives its paths from `$PSScriptRoot` - never hard-code
  the spaced OneDrive path. Always quote paths and use `-LiteralPath`.
- **Non-destructive:** automation never overwrites or deletes user files. Moves are
  logged and collision-safe (` (n)` suffix).
- **Format on save** is enabled per-project (`.vscode/settings.json`).

## 5. Terminal error-validation procedure

1. Run the relevant `_hub` script in its **dry-run / preview** form first.
2. Read the log (`_hub/logs/*.log`) before trusting an automated run.
3. For MATLAB code, validate statically (Code Analyzer / `checkcode`) before
   executing; never run `startup.m` / `eng_hub` through the MCP bridge (they block
   on `input()` and hang the shared session).
4. Report failures with the actual output - never claim success unverified.
