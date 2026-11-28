#!/usr/bin/env python3
"""agent-kit context control (stdlib only): ONE place that decides how much the hooks inject.

  ctx.py status                 effective mode, knobs, breaker state
  ctx.py set full|lean|off      persist the mode for this project (.claude/agent-kit/context)
  ctx.py reset                  close the compaction breaker and forget demanded skills
  ctx.py mode                   (hooks) print the effective mode
  ctx.py compaction             (hook) record one compaction
  ctx.py breaker                (hooks) print "open" and exit 0 when compactions come too fast, else exit 1
  ctx.py skills SID a,b,c       (hook) print the skills still worth demanding: capped, once per session

Modes (precedence: env AGENT_KIT_CONTEXT > .claude/agent-kit/context > lean):
  full  every injection as before the breaker existed (track + handoff after each compaction, all required skills)
  lean  default: after a compaction only branch + state-file path + "do not reload"; <= MAX_SKILLS skills per
        prompt, each demanded once per session; handoff capped
  off   nothing but a one-line banner; no skills demanded

Breaker: >= BREAKER_N compactions within BREAKER_MIN minutes means the context refills right after each
compaction. While open, the hooks inject the bare minimum and tell the agent to stop loading things.

Knobs (env): AGENT_KIT_CONTEXT, AGENT_KIT_MAX_SKILLS (2), AGENT_KIT_BREAKER_N (2), AGENT_KIT_BREAKER_MIN (15),
AGENT_KIT_HANDOFF_LINES (40), AGENT_KIT_HANDOFF_BYTES (3000). State lives outside the repo; counts only.
"""
import json, os, sys, time, zlib
from pathlib import Path

PROJ = os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
STATE = Path(os.environ.get("AGENT_KIT_STATE") or Path.home() / ".local/state/agent-kit")
PID = f"{zlib.crc32(PROJ.encode()):08x}"
COMPACTIONS = STATE / f"{PID}.compactions"
SKILLS = STATE / f"{PID}.skills.json"
MODE_FILE = Path(PROJ) / ".claude" / "agent-kit" / "context"
MODES = ("full", "lean", "off")


def num(name, default, lo=0):
    try:
        return max(lo, int(os.environ.get(name, default)))
    except ValueError:
        return default


def mode():
    m = (os.environ.get("AGENT_KIT_CONTEXT") or "").strip().lower()
    if m not in MODES:
        try:
            m = MODE_FILE.read_text().strip().lower()
        except OSError:
            m = ""
    return m if m in MODES else "lean"


def _load(path, default):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return default


def _save(path, data):
    try:
        STATE.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(data))
    except OSError:
        pass


def recent_compactions():
    window = num("AGENT_KIT_BREAKER_MIN", 15, 1) * 60
    now = time.time()
    return [t for t in _load(COMPACTIONS, []) if isinstance(t, (int, float)) and now - t <= window]


def breaker_open():
    return len(recent_compactions()) >= num("AGENT_KIT_BREAKER_N", 2, 2)


def record_compaction():
    _save(COMPACTIONS, (recent_compactions() + [int(time.time())])[-20:])


def pick_skills(sid, wanted):
    """Capped and deduplicated per session. off / open breaker -> none. Without a session id: capped only."""
    if mode() == "off" or breaker_open():
        return []
    cap = num("AGENT_KIT_MAX_SKILLS", 2)
    if mode() == "full":
        cap = len(wanted)
    seen = _load(SKILLS, {}) if sid else {}
    done = set(seen.get(sid, []))
    fresh = [s for s in wanted if s and s not in done][:cap]
    if sid and fresh:
        seen[sid] = sorted(done | set(fresh))
        for old in list(seen)[:-30]:  # keep the file small
            seen.pop(old, None)
        _save(SKILLS, seen)
    return fresh


def status():
    n, w = num("AGENT_KIT_BREAKER_N", 2, 2), num("AGENT_KIT_BREAKER_MIN", 15, 1)
    src = "env AGENT_KIT_CONTEXT" if (os.environ.get("AGENT_KIT_CONTEXT") or "").strip().lower() in MODES else (
        ".claude/agent-kit/context" if MODE_FILE.exists() else "default")
    print(f"mode: {mode()} ({src})")
    print(f"max skills demanded per prompt: {num('AGENT_KIT_MAX_SKILLS', 2)} (each once per session; 0 = none)")
    print(f"handoff injected at most: {num('AGENT_KIT_HANDOFF_LINES', 40)} lines / {num('AGENT_KIT_HANDOFF_BYTES', 3000)} bytes")
    print(f"breaker: {'OPEN' if breaker_open() else 'closed'} - {len(recent_compactions())} compaction(s) in the last {w} min (opens at {n})")
    print("change: ctx.py set full|lean|off  ·  close breaker: ctx.py reset")


def main(argv):
    cmd = argv[0] if argv else "status"
    if cmd == "mode":
        print(mode())
    elif cmd == "compaction":
        record_compaction()
    elif cmd == "breaker":
        if breaker_open():
            print("open")
            return 0
        return 1
    elif cmd == "skills":
        sid = argv[1] if len(argv) > 1 else ""
        print(",".join(pick_skills(sid, [s for s in (argv[2] if len(argv) > 2 else "").split(",") if s])))
    elif cmd == "set":
        m = (argv[1] if len(argv) > 1 else "").lower()
        if m not in MODES:
            print("usage: ctx.py set full|lean|off", file=sys.stderr)
            return 2
        MODE_FILE.parent.mkdir(parents=True, exist_ok=True)
        MODE_FILE.write_text(m + "\n")
        status()
    elif cmd == "reset":
        for p in (COMPACTIONS, SKILLS):
            try:
                p.unlink()
            except OSError:
                pass
        print("breaker closed; demanded-skills memory cleared")
    elif cmd == "status":
        status()
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
