# inbox_gemini.md  --  Architect channel  (Gemini -> Claude)

> This file is the **trigger**. The orchestrator watchdog watches this file's
> modified-timestamp. The moment you **save** this file, Claude Code is woken up
> automatically, reads everything below the `=== TASK ===` marker, and executes it
> inside `active_workspace/`. It logs what it did to `outbox_claude.md`.
>
> WORKFLOW:
>   1. Ask Gemini (the Architect) for a system design / physics / control-law spec.
>   2. Paste Gemini's output below the `=== TASK ===` line.
>   3. Hit Ctrl+S (Save). Watch Terminal 1 flash and Claude start building.
>
> RULES the watchdog passes to Claude (so you do not have to repeat them):
>   - Build real files inside `active_workspace/` (non-destructive, never overwrite).
>   - Follow the Projects `CLAUDE.md` conventions (ASCII scripts, real parameters).
>   - Do NOT edit this inbox file (that would re-trigger the loop).
>   - Append a timestamped summary to `outbox_claude.md` when done.

=== TASK ===

(Paste Gemini's architecture / spec here, then SAVE this file.)

Example to try first:
"Create a Python module `pump_model.py` that simulates a centrifugal pump's
cavitation margin (NPSH available vs required) from inlet pressure, temperature,
and flow rate. Include a quick self-test under `if __name__ == '__main__'`."
