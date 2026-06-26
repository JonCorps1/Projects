#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
orchestrator.py  --  Multi-Agent Bridge Watchdog  (Gemini -> Claude Code)

Watches inbox_gemini.md for a save (modified-timestamp change). The moment the
Architect channel changes, it wakes a headless Claude Code instance, hands it the
pasted spec, and tells it to build the result inside active_workspace/ and log a
summary to outbox_claude.md.

Design notes (principal-engineer rigor):
  * Stdlib only: time, os, subprocess (+ a little hashlib/shutil/ctypes/sys).
  * All paths derive from __file__ -- never hard-codes the spaced OneDrive path
    (Projects CLAUDE.md rule).
  * Self-trigger-proof: it watches ONLY the inbox; Claude writes the outbox /
    active_workspace, never the inbox, so the loop cannot feed itself. The
    baseline timestamp is also re-synced after every run as a second guard.
  * Re-entrancy-safe: subprocess.run/Popen is blocking, so a new save that lands
    while Claude is still working is absorbed into the next poll, not stacked.
  * Sandboxed by default: Claude runs with cwd = _agent_bridge and the
    "acceptEdits" permission mode, so its blast radius is this bridge folder.
    Flip FULL_AUTONOMY = True to let it run shell tools and touch the whole tree.
  * Console is ASCII-only so legacy Windows code pages never mojibake the banner.
"""

import os
import sys
import time
import hashlib
import shutil
import subprocess

# ===========================================================================
#  CONFIG  --  the only block you should ever need to edit
# ===========================================================================

POLL_SECONDS = 1.5          # how often to check the inbox timestamp
HEARTBEAT_EVERY = 40        # idle polls between "still watching" dim ticks

# --- Autonomy / safety ------------------------------------------------------
# DEFAULT (safe): Claude may create/edit files inside _agent_bridge only, and
# cannot run shell commands without them being denied. Perfect for "build code
# in active_workspace/". This is what lets the demo run immediately and safely.
#
# FULL_AUTONOMY = True : Claude runs with --dangerously-skip-permissions and the
# Projects master root as its working dir, so it can call _hub\new_project.ps1,
# run PowerShell, scaffold real project tracks, etc. More power, less guardrail.
# Turn this on only once you trust the loop.
FULL_AUTONOMY = False

# DRY_RUN = True (or pass --dry-run) prints the exact claude command it WOULD run
# without executing it. Great for the very first smoke test.
DRY_RUN = "--dry-run" in sys.argv

# Optional explicit model, e.g. "claude-opus-4-8". None = use Claude's default.
CLAUDE_MODEL = None

# ===========================================================================
#  PATHS  (all relative to this file -- portable across PC / laptop / OneDrive)
# ===========================================================================

BRIDGE_DIR   = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.dirname(BRIDGE_DIR)
INBOX        = os.path.join(BRIDGE_DIR, "inbox_gemini.md")
OUTBOX       = os.path.join(BRIDGE_DIR, "outbox_claude.md")
ACTIVE_WS    = os.path.join(BRIDGE_DIR, "active_workspace")
LOG_DIR      = os.path.join(BRIDGE_DIR, "logs")
LOG_FILE     = os.path.join(LOG_DIR, "bridge.log")

TASK_MARKER  = "=== TASK ==="

# ===========================================================================
#  ANSI COLOR  (enable virtual-terminal processing on legacy Windows consoles)
# ===========================================================================

def _enable_ansi():
    if os.name != "nt":
        return
    try:
        import ctypes
        kernel32 = ctypes.windll.kernel32
        # STD_OUTPUT_HANDLE = -11 ; ENABLE_VIRTUAL_TERMINAL_PROCESSING = 0x4
        handle = kernel32.GetStdHandle(-11)
        mode = ctypes.c_uint32()
        if kernel32.GetConsoleMode(handle, ctypes.byref(mode)):
            kernel32.SetConsoleMode(handle, mode.value | 0x0004)
    except Exception:
        pass  # VS Code's integrated terminal already speaks ANSI; ignore failures.

_enable_ansi()

RESET   = "\033[0m";  BOLD = "\033[1m";  DIM = "\033[2m"
RED     = "\033[91m"; GREEN = "\033[92m"; YELLOW = "\033[93m"
BLUE    = "\033[94m"; MAGENTA = "\033[95m"; CYAN = "\033[96m"; WHITE = "\033[97m"
BG_GRN  = "\033[42m"; BG_BLU = "\033[44m"; BLACK = "\033[30m"

# ===========================================================================
#  RESOLVE THE CLAUDE CLI
# ===========================================================================

def resolve_claude():
    exe = shutil.which("claude")
    if exe:
        return exe
    fallback = os.path.expanduser(os.path.join("~", ".local", "bin", "claude.exe"))
    return fallback if os.path.exists(fallback) else None

CLAUDE_EXE = resolve_claude()

# ===========================================================================
#  HELPERS
# ===========================================================================

def stamp():
    return time.strftime("%Y-%m-%d %H:%M:%S")

def log(line):
    """Append to the durable bridge log (Terminal 2 tails this)."""
    try:
        os.makedirs(LOG_DIR, exist_ok=True)
        with open(LOG_FILE, "a", encoding="utf-8") as f:
            f.write(line.rstrip("\n") + "\n")
    except Exception:
        pass

def emit(console_line, log_line=None):
    """Print to Terminal 1 AND append to the log."""
    print(console_line, flush=True)
    log(log_line if log_line is not None else _strip_ansi(console_line))

def _strip_ansi(s):
    out, i = [], 0
    while i < len(s):
        if s[i] == "\033":
            j = s.find("m", i)
            if j != -1:
                i = j + 1
                continue
        out.append(s[i]); i += 1
    return "".join(out)

def safe_mtime(path):
    try:
        return os.path.getmtime(path)
    except OSError:
        return None

def read_text(path):
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""

def extract_task(text):
    """Return the spec pasted below the TASK marker, or '' if there is none."""
    idx = text.find(TASK_MARKER)
    body = (text[idx + len(TASK_MARKER):] if idx != -1 else text).strip()
    # Ignore the placeholder / example so a bare save does not fire a run.
    if not body or body.startswith("(Paste"):
        return ""
    return body

def task_hash(body):
    return hashlib.sha1(body.encode("utf-8", "replace")).hexdigest()

# ===========================================================================
#  BANNERS
# ===========================================================================

def banner_startup():
    bar = "=" * 70
    print(f"{CYAN}{bar}{RESET}", flush=True)
    print(f"{BOLD}{CYAN}  MULTI-AGENT BRIDGE  ::  WATCHDOG ONLINE{RESET}", flush=True)
    print(f"{CYAN}{bar}{RESET}", flush=True)
    mode = (f"{RED}{BOLD}FULL AUTONOMY (skip-permissions){RESET}" if FULL_AUTONOMY
            else f"{GREEN}sandboxed (acceptEdits, scope=_agent_bridge){RESET}")
    cli  = (f"{GREEN}{CLAUDE_EXE}{RESET}" if CLAUDE_EXE
            else f"{RED}NOT FOUND on PATH{RESET}")
    print(f"  {WHITE}Watching :{RESET} {YELLOW}inbox_gemini.md{RESET}", flush=True)
    print(f"  {WHITE}Sandbox  :{RESET} active_workspace/", flush=True)
    print(f"  {WHITE}Mode     :{RESET} {mode}", flush=True)
    print(f"  {WHITE}Claude   :{RESET} {cli}", flush=True)
    if DRY_RUN:
        print(f"  {WHITE}DRY-RUN  :{RESET} {YELLOW}ON -- will print the command, not run it{RESET}", flush=True)
    print(f"{DIM}  Paste Gemini's spec into inbox_gemini.md and SAVE to fire.  Ctrl+C to stop.{RESET}", flush=True)
    print(f"{CYAN}{bar}{RESET}", flush=True)
    log(f"[{stamp()}] WATCHDOG ONLINE  full_autonomy={FULL_AUTONOMY} dry_run={DRY_RUN} claude={CLAUDE_EXE}")

def banner_trigger():
    bar = "*" * 70
    print("", flush=True)
    print(f"{BG_GRN}{BLACK}{BOLD} {bar} {RESET}", flush=True)
    print(f"{BG_GRN}{BLACK}{BOLD}  GEMINI INPUT DETECTED  ->  PASSING TO CLAUDE CODE EXECUTION  {RESET}", flush=True)
    print(f"{BG_GRN}{BLACK}{BOLD} {bar} {RESET}", flush=True)
    print(f"{DIM}  [{stamp()}]  inbox_gemini.md changed -- waking Claude Code...{RESET}", flush=True)
    log(f"[{stamp()}] GEMINI INPUT DETECTED -> PASSING TO CLAUDE CODE EXECUTION")

# ===========================================================================
#  PROMPT + COMMAND CONSTRUCTION
# ===========================================================================

def build_prompt():
    return (
        "You are the EXECUTION agent in a multi-agent bridge. The ARCHITECT (Gemini) "
        "just wrote a spec into inbox_gemini.md.\n\n"
        f"1. Read the spec below the '{TASK_MARKER}' marker in:\n   {INBOX}\n"
        f"2. Implement it as real, working files INSIDE this sandbox folder:\n   {ACTIVE_WS}\n"
        "   Write complete, runnable code -- no placeholders or TODO stubs.\n"
        "3. Follow the Projects CLAUDE.md conventions: ASCII-only for .ps1/.bat, "
        "real parameters, non-destructive (never overwrite an existing file without "
        "good reason), derive paths from the script's own location.\n"
        "4. Do NOT modify inbox_gemini.md (that would re-trigger this loop).\n"
        f"5. When finished, APPEND a concise, timestamped summary of what you built "
        f"(files created + one-line purpose each) to:\n   {OUTBOX}\n"
        "Keep going until the spec is fully realized."
    )

def build_command(prompt):
    cmd = [CLAUDE_EXE, "-p", prompt]
    if FULL_AUTONOMY:
        cmd += ["--dangerously-skip-permissions"]
    else:
        cmd += ["--permission-mode", "acceptEdits"]
    if CLAUDE_MODEL:
        cmd += ["--model", CLAUDE_MODEL]
    return cmd

def run_claude():
    if CLAUDE_EXE is None:
        emit(f"{RED}[ERROR] 'claude' CLI not found on PATH. Install it or fix PATH, "
             f"then re-save the inbox.{RESET}")
        return

    prompt = build_prompt()
    cmd = build_command(prompt)
    # Run Claude in the master root when full-autonomy (so it can reach _hub),
    # otherwise pin it to the bridge folder so the sandbox is the blast radius.
    workdir = PROJECT_ROOT if FULL_AUTONOMY else BRIDGE_DIR

    printable = " ".join((f'"{c}"' if " " in c else c) for c in cmd[:2]) + " <prompt> " + " ".join(cmd[3:])
    emit(f"{DIM}  > {printable}{RESET}", f"[{stamp()}] EXEC: {printable}  (cwd={workdir})")

    if DRY_RUN:
        emit(f"{YELLOW}  [DRY-RUN] command not executed.{RESET}")
        return

    t0 = time.time()
    try:
        proc = subprocess.Popen(
            cmd, cwd=workdir,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            text=True, encoding="utf-8", errors="replace", bufsize=1,
        )
    except FileNotFoundError:
        emit(f"{RED}[ERROR] Could not launch claude. Check the CLI path.{RESET}")
        return
    except Exception as exc:
        emit(f"{RED}[ERROR] Failed to start claude: {exc}{RESET}")
        return

    print(f"{DIM}  {'-'*66}{RESET}", flush=True)
    for line in proc.stdout:
        line = line.rstrip("\n")
        print(f"{DIM}  | {RESET}{line}", flush=True)
        log(f"    {line}")
    proc.wait()
    dt = time.time() - t0
    print(f"{DIM}  {'-'*66}{RESET}", flush=True)

    if proc.returncode == 0:
        emit(f"{GREEN}{BOLD}  [DONE] Claude finished in {dt:0.1f}s. See outbox_claude.md + active_workspace/.{RESET}",
             f"[{stamp()}] DONE rc=0 elapsed={dt:0.1f}s")
    else:
        emit(f"{YELLOW}{BOLD}  [EXIT {proc.returncode}] Claude returned a non-zero code after {dt:0.1f}s. "
             f"Check the lines above.{RESET}",
             f"[{stamp()}] EXIT rc={proc.returncode} elapsed={dt:0.1f}s")

# ===========================================================================
#  MAIN WATCH LOOP
# ===========================================================================

def main():
    # Ensure the bus files exist so the watcher and tail never race on a missing file.
    os.makedirs(LOG_DIR, exist_ok=True)
    os.makedirs(ACTIVE_WS, exist_ok=True)
    if not os.path.exists(INBOX):
        with open(INBOX, "w", encoding="utf-8") as f:
            f.write(f"# inbox_gemini.md\n\n{TASK_MARKER}\n\n(Paste Gemini's spec here, then SAVE.)\n")

    banner_startup()

    # Baseline: record current state WITHOUT firing, so pre-existing content on
    # launch does not auto-trigger a run.
    last_mtime = safe_mtime(INBOX)
    last_hash = task_hash(extract_task(read_text(INBOX)))
    idle = 0

    try:
        while True:
            time.sleep(POLL_SECONDS)
            mtime = safe_mtime(INBOX)

            if mtime is None:
                continue  # file briefly missing (mid-save / sync); try again.

            if mtime == last_mtime:
                idle += 1
                if idle % HEARTBEAT_EVERY == 0:
                    print(f"{DIM}  [{stamp()}] watching... (saved? nothing new in inbox){RESET}", flush=True)
                continue

            # Timestamp moved. Confirm the TASK body actually changed and is real.
            body = extract_task(read_text(INBOX))
            h = task_hash(body)
            last_mtime = mtime  # consume the timestamp regardless, so we do not spin.

            if not body:
                print(f"{DIM}  [{stamp()}] inbox saved but no task under the marker -- ignoring.{RESET}", flush=True)
                last_hash = h
                idle = 0
                continue

            if h == last_hash:
                print(f"{DIM}  [{stamp()}] inbox saved but task text is unchanged -- ignoring.{RESET}", flush=True)
                idle = 0
                continue

            # Real, new task -> fire.
            idle = 0
            banner_trigger()
            run_claude()

            # Re-sync the baseline AFTER the run: absorb any timestamp drift that
            # happened while Claude was working, and remember this task so an
            # identical re-save will not re-fire.
            last_mtime = safe_mtime(INBOX)
            last_hash = h
            print(f"{CYAN}  ...back to watching inbox_gemini.md.{RESET}\n", flush=True)

    except KeyboardInterrupt:
        print(f"\n{MAGENTA}{BOLD}  Watchdog stopped. Bridge is offline.{RESET}", flush=True)
        log(f"[{stamp()}] WATCHDOG STOPPED (Ctrl+C)")


if __name__ == "__main__":
    main()
