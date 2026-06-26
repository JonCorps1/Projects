# _agent_bridge -- Real-Time Multi-Agent Bridge

The **event layer** on top of the `_hub` control center. It turns the
Gemini -> Claude -> Copilot pattern (CLAUDE.md section 1) into a *file-triggered
automatic loop*: save a spec, and Claude Code wakes up and builds it -- no copy,
paste, or "go" button.

```
   GEMINI (Architect)            CLAUDE CODE (Execution)         COPILOT (Inline)
   you paste a spec   ──save──▶  orchestrator.py wakes it  ──▶   you open the files
   into inbox_gemini.md          builds in active_workspace/      it autocompletes
                                 logs to outbox_claude.md
```

## Files

| Path | Role |
|------|------|
| `inbox_gemini.md` | **Trigger.** Paste Gemini's spec below the `=== TASK ===` line and SAVE. |
| `orchestrator.py` | **Watchdog.** Polls the inbox timestamp; wakes Claude on a real change. |
| `active_workspace/` | **Sandbox.** Where Claude writes the generated code (its default blast radius). |
| `outbox_claude.md` | **Ledger.** Append-only history of what Claude built each run. |
| `logs/bridge.log` | Live stream that Terminal 2 tails. (git-ignored) |

## Start it

Press **Ctrl+Shift+B** in VS Code -> runs the `Start Multi-Agent Bridge` task,
which opens two split terminals:

- **Terminal 1** -- the watchdog (`python orchestrator.py`).
- **Terminal 2** -- the live `bridge.log` tail (Claude's execution stream).

Or from a terminal:

```powershell
python "_agent_bridge/orchestrator.py"            # live
python "_agent_bridge/orchestrator.py" --dry-run  # prints the claude command, runs nothing
```

## The loop, step by step

1. Ask **Gemini** for an architecture / physics / control-law spec.
2. Paste it into `inbox_gemini.md` **below `=== TASK ===`** and hit **Ctrl+S**.
3. Terminal 1 flashes **`GEMINI INPUT DETECTED -> PASSING TO CLAUDE CODE EXECUTION`**
   and Claude starts building in `active_workspace/`.
4. Open any generated file -> **Copilot** is live for inline fine-tuning.
5. Promote a mature build into a real project track with `..\_hub\new_project.ps1`.

## Safety / autonomy switch (orchestrator.py CONFIG block)

- **Default `FULL_AUTONOMY = False`** -- Claude runs with `--permission-mode acceptEdits`
  and `cwd = _agent_bridge`, so it can create/edit files **only inside this bridge
  folder** and cannot run shell tools unprompted. Safe to leave running.
- **`FULL_AUTONOMY = True`** -- Claude runs with `--dangerously-skip-permissions`
  and `cwd = Projects root`, so it can call `_hub` scripts, run PowerShell, and
  scaffold real project tracks. More power; turn on only when you trust the loop.
- **`--dry-run`** -- prints the exact `claude` command without executing (first smoke test).

## Why it cannot loop on itself

The watchdog watches **only** `inbox_gemini.md`. Claude is told never to edit the
inbox; it writes the outbox and `active_workspace/`. After each run the watchdog
re-syncs its baseline timestamp and remembers the task hash, so an identical
re-save will not re-fire. A save with no real task under the marker is ignored.

## Requirements

- `claude` CLI on PATH (found at `~/.local/bin/claude.exe`) and logged in.
- Python 3 on PATH (`python`).
- Approve VS Code's one-time "Allow Automatic Tasks" prompt for the on-open sync.
