# active_workspace/  --  Claude's secure build sandbox

This is where the watchdog points Claude Code when it wakes up. Everything Claude
generates from a Gemini spec (Python modules, C++ firmware, MATLAB, scaffolding)
lands **here**, so its blast radius is contained to this folder by default.

- The orchestrator runs Claude with this directory (and `_agent_bridge/`) as its
  only writable scope unless you flip on FULL AUTONOMY in `orchestrator.py`.
- Open the files Claude creates here to let **GitHub Copilot** take over for inline
  fine-tuning -- that is the Claude -> Copilot handoff.
- When a build is mature, promote it into a real project track with
  `..\_hub\new_project.ps1` (firmware -> 01_Firmware, sim -> 02_Simulation, etc.).

Nothing here is precious by default; treat it as the staging area between
"architecture pasted" and "promoted into a project."
