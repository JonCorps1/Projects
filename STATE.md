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
> - RESOLVED 2026-06-26: `.vscode/settings.json` now created at root, mirroring the
>   `.code-workspace` watcher/search exclusions so File Watcher exhaustion cannot happen
>   in folder-open mode (CAD/binaries excluded; .m .slx .c .cpp .kicad_sch stay watched).
>   It deliberately omits the project-folder hides (those only declutter the multi-root group).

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
- [x] `.vscode/settings.json` folder-mode mirror of the workspace watcher/search exclusions (2026-06-26).
- [x] `_hub/vscode_hub.ps1` + `open_vscode_hub.bat`: VS Code project chooser (analogous to MATLAB eng_hub) - open ONE project at a time instead of force-loading every folder via the .code-workspace (2026-06-26).
- [x] `_agent_bridge` Multi-Agent Bridge (Gemini -> Claude -> Copilot) INITIALIZED & verified (2026-06-26):
      `orchestrator.py` watchdog runs healthy (stdlib-only; subprocess uses argv-list form,
      no shell=True, so spaced paths never split). Launch via Ctrl+Shift+B ("Start Multi-Agent
      Bridge") -> two terminals: Watchdog + Live Execution Log.
- [x] Spaced-path hardening (2026-06-26): the PowerShell-launching VS Code tasks
      ("Auto: Workstation Sync", "Bridge: Live Execution Log" in `.vscode/tasks.json`;
      "Projects Hub" in `Master_Brain.code-workspace`) converted from `type:shell` to
      `type:process` so VS Code passes the spaced OneDrive `${workspaceFolder}` path as one
      literal argv element - eliminates the "'C:\...\OneDrive' is not recognized" PowerShell
      parse error. ("Bridge: Watchdog" was already `type:process`.)

## Phase 2 - Mathematical Simulation Model Integration  -  [PENDING]

- [ ] `Smart_Pump_Anti_Cavitation` cavitation-detection model (MATLAB/Simulink).
- [ ] ESP32 + MPU6050 + MLX90614 firmware (I2C SDA=GPIO21 / SCL=GPIO22).
- [ ] KiCad sensor-board schematic + PCB.
- [ ] FreeCAD pump-housing / sensor-mount geometry.
- [ ] Hardware <-> simulation co-validation via `WORKSPACE_BRIDGE.md`.

---

### Pending USER actions (cannot be done from the agent sandbox)
- [~] GitHub remote linkage (PARTIAL - 2026-06-26):
      - DONE by agent: `origin` added -> https://github.com/JonCorps1/Projects.git ;
        branch `main` confirmed ; local commit `6f53447` (Phase 1 infra) ready to push.
      - BLOCKED: `git push -u origin main` returns HTTP 403 -
        "Permission to JonCorps1/Projects.git denied to JonCorps". The cached Git
        Credential Manager token authenticates as the WRONG account (`JonCorps`),
        which has no write access to `JonCorps1/Projects`. This is an authorization
        failure, so retrying alone will not help - the stale credential must be cleared.
      - USER FIX (interactive; sandbox cannot enter credentials):
          1. Clear the github.com credential (Windows Credential Manager -> remove
             `git:https://github.com`, OR `git credential-manager github logout`).
          2. Confirm `JonCorps1` has write access to the repo (owner/collaborator).
          3. Re-run `git push -u origin main` -> sign in as `JonCorps1` when GCM prompts.
      - After the push succeeds, `@{u}` tracking is set and `sync_workstation.ps1`
        + the post-commit hook handle PC<->Laptop sync. (Until then, the on-open
        sync task's push step no-ops gracefully - it never breaks the repo.)
- [ ] Run `_hub\install_hub_tasks.ps1` from an interactive PowerShell to register
      `Projects_Workstation_Sync` (scheduled-task registration is denied to the
      sandbox: HRESULT 0x80070005).
- [ ] (If desired) re-share the MATLAB MCP session: in MATLAB run `shareMATLABSession`.
- [ ] Right-click the `Projects` folder -> "Always keep on this device" to stop OneDrive
      Files On-Demand from dehydrating cloud-only files (which makes Git report phantom
      deletions). If git ever shows ` D ` for a file you did not delete, restore it with
      `git checkout -- ":(literal)<path>"` -- it is safe in the last commit.
