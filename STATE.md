# STATE.md - Projects Workspace Live Ledger

**Root:** `...\Documents\Projects`  ·  **Last updated:** 2026-06-26

---

> **Session restore verified - 2026-06-26 (Claude Code; MATLAB R2026a bridge live).**
> Workspace discovery + automation integrity pass complete. All configs intact and
> parsing cleanly; no repairs required.
> - Root layout, `_hub/`, `Shared_Libraries_&_Tools/`, `Smart_Pump_Anti_Cavitation/` all present.
> - Watcher/search/exclude config lives in `Master_Brain.code-workspace` (valid JSON):
>   CAD + binaries excluded, core dev files (.m .slx .c .cpp .kicad_sch) stay watched.
> - `sort_projects.ps1` routing aligns with `file_routing.json` and on-disk tracks (dry-run-safe).
> - MATLAB MCP session bridge: DETECTED (R2026a Update 2).
> - Note: no `.vscode/settings.json` exists; exclusions are intentionally held in the
>   `.code-workspace` (Phase 1 item). Open the workspace file (not the bare folder) to inherit them.

---

## Phase 1 - Multi-Agent DevOps Infrastructure  -  [100% COMPLETE]

- [x] `Projects` established as the master root.
- [x] `_hub/` control center: cockpit, scaffolder, sorter, Git mirror, task installers.
- [x] `file_routing.json` single-source routing table.
- [x] Root memory hierarchy: `CLAUDE.md`, `STATE.md`, `WORKSPACE_BRIDGE.md`.
- [x] `_templates/` pack for one-command project scaffolding.
- [x] Git + OneDrive sync-proofing (`.gitignore`, `.gitattributes`).
- [x] MATLAB userpath path-linked to `Projects` (non-destructive; thesis projects untouched).
- [x] "Agents on open" wiring: PowerShell profile greeting + VS Code folder-open task.
- [x] `Shared_Libraries_&_Tools/` global tool container (SOLIDWORKS, Arduino, PlatformIO, LTspice migrated out of root).
- [x] Sorter v2: `globalTracks` routing to the shared container + `-Quiet` silent telemetry + hidden error log.
- [x] `sync_workstation.ps1` two-way cross-device sync (pull-rebase + commit + push; supersedes `git_projects_mirror.ps1`) + push-only `post-commit` hook for instant propagation.
- [x] `Master_Brain.code-workspace` multi-root cockpit: named sidebar groups + CAD/binary watcher exclusions (core dev files stay watched).

## Phase 2 - Mathematical Simulation Model Integration  -  [PENDING]

- [ ] `Smart_Pump_Anti_Cavitation` cavitation-detection model (MATLAB/Simulink).
- [ ] ESP32 + MPU6050 + MLX90614 firmware (I2C SDA=GPIO21 / SCL=GPIO22).
- [ ] KiCad sensor-board schematic + PCB.
- [ ] FreeCAD pump-housing / sensor-mount geometry.
- [ ] Hardware <-> simulation co-validation via `WORKSPACE_BRIDGE.md`.

---

### Pending USER actions (cannot be done from the agent sandbox)
- [ ] Link the GitHub remote for THIS Projects repo (separate from the MATLAB `matworks`
      mirror), then first push:
        `git remote add origin https://github.com/<you>/<projects-repo>.git`
        `git push -u origin main`
      After that, `sync_workstation.ps1` + the post-commit hook handle PC<->Laptop sync.
- [ ] Run `_hub\install_hub_tasks.ps1` from an interactive PowerShell to register
      `Projects_Workstation_Sync` (scheduled-task registration is denied to the
      sandbox: HRESULT 0x80070005).
- [ ] (If desired) re-share the MATLAB MCP session: in MATLAB run `shareMATLABSession`.
- [ ] Right-click the `Projects` folder -> "Always keep on this device" to stop OneDrive
      Files On-Demand from dehydrating cloud-only files (which makes Git report phantom
      deletions). If git ever shows ` D ` for a file you did not delete, restore it with
      `git checkout -- ":(literal)<path>"` -- it is safe in the last commit.
