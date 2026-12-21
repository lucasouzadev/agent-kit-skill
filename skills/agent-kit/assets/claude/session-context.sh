#!/usr/bin/env bash
# agent-kit: prints the active session state; Claude Code adds stdout to context.
# Read-only: no writes, no network. Keep output small (it costs tokens every session).
set -u
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/lib.sh"
cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0
event="${1:-startup}"
sid=""; [ -t 0 ] || sid="$(cat 2>/dev/null | "$PY" -c 'import json,sys
try: print(json.load(sys.stdin).get("session_id",""))
except Exception: print("")' 2>/dev/null)"
[ -n "$PY" ] && ( "$PY" "$here/metrics.py" log session kind="$event" session="$sid" >/dev/null 2>&1 & ) || true
if [ -z "$PY" ]; then
  echo "[agent-kit] WARNING: Python 3 not found. Hooks action-guard (asks before risky commands), intent-brief, usage-guard, metrics and the integrity check are INACTIVE. The approval gate is text-only until Python 3 is installed (Windows: use Git Bash or WSL)."
fi
if [ "$event" = startup ] && [ -n "$PY" ] && [ -f "$here/verify.py" ]; then
  changed="$("$PY" "$here/verify.py" 2>/dev/null | head -5)"
  [ -n "$changed" ] && { echo "[agent-kit] WARNING: kit files differ from the install manifest (hooks run on every session; review before trusting):"; echo "$changed" | sed 's/^/  /'; }
fi
if [ "$event" = startup ] && [ -n "$PY" ] && [ -f "$here/update.py" ]; then
  note="$("$PY" "$here/update.py" notice 2>/dev/null)"; [ -n "$note" ] && echo "$note"
  # Opt-in only (AGENT_KIT_AUTOCHECK=1): the one place a hook may touch the network, at most weekly.
  if [ "${AGENT_KIT_AUTOCHECK:-0}" = 1 ]; then ( "$PY" "$here/update.py" check --quiet --if-stale >/dev/null 2>&1 & ) || true; fi
fi
# A fresh session (startup, or /clear) ends any compaction loop: close the breaker.
[ -n "$PY" ] && { [ "$event" = startup ] || [ "$event" = clear ]; } && "$PY" "$here/ctx.py" reset >/dev/null 2>&1
# Context control (ctx.py): full | lean (default) | off, plus a breaker for compaction loops. See CONTEXT-BUDGET.md.
cmode=lean; [ -n "$PY" ] && cmode="$("$PY" "$here/ctx.py" mode 2>/dev/null || echo lean)"
brk=""; [ -n "$PY" ] && [ "$("$PY" "$here/ctx.py" breaker 2>/dev/null)" = open ] && brk=open
HL=40; HB=3000
if [ -n "$PY" ]; then
  HL="$("$PY" -c 'import os;print(os.environ.get("AGENT_KIT_HANDOFF_LINES") or 40)' 2>/dev/null || echo 40)"
  HB="$("$PY" -c 'import os;print(os.environ.get("AGENT_KIT_HANDOFF_BYTES") or 3000)' 2>/dev/null || echo 3000)"
fi
case "$HL" in ''|*[!0-9]*) HL=40;; esac; case "$HB" in ''|*[!0-9]*) HB=3000;; esac
state_hint() {
  for cfg in .claude/agent-kit/handoff-paths .claude/handoff-paths; do
    [ -f "$cfg" ] && while IFS= read -r p; do [ -n "$p" ] && { echo "$p"; return; }; done < "$cfg"
  done
  for f in HANDOFF.md docs/agents/HANDOFF.md docs/HANDOFF.md; do [ -e "$f" ] && { echo "$f"; return; }; done
}
# Canary reminder (standard/CANARY.md) on every session event, not only startup: after /clear the conversation
# holds no form of address, and after /compact or a resume the agent forgot to keep using it. Never the value itself.
CANARY="[agent-kit] Canary: every reply contains the form of address the owner gave in this conversation, preferably as the first word; if none is in it (new session or after /clear), ask once, then start replies with CANARY NOT CONFIGURED."
if [ "$cmode" = off ] || { [ "$event" = compact ] && { [ "$cmode" != full ] || [ -n "$brk" ]; }; }; then
  # Minimal injection: after a compaction the track, the commits and the state file are NOT re-dumped,
  # because telling the agent to reload everything is what refills the context and compacts again.
  echo "[agent-kit] session ${event} (context: ${cmode}${brk:+, compaction breaker OPEN})."
  if [ "$event" = compact ]; then
    echo "Replies: at most 15 short lines; after a change, the Cause / Choice / Concept lines."
    git rev-parse --git-dir >/dev/null 2>&1 && echo "branch: $(git branch --show-current 2>/dev/null)  dirty files: $(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
    sh="$(state_hint)"; echo "State file: ${sh:-none yet (write HANDOFF.md before the next compaction)} (read it only if the next step needs it; recorded approvals live there)."
    echo "Do NOT reload skills, AGENTS.md or files the summary already covers; read line ranges only, search before reading. Re-check recorded approvals before writing anything."
  fi
  [ "$cmode" = off ] || echo "$CANARY"
  if [ -n "$brk" ]; then
    echo "[agent-kit] WARNING: compactions are coming back-to-back: the context refills right after each one. STOP loading skills and reading whole files. Tell the owner in one line: run /clear and continue from the state file (or: python3 .claude/agent-kit/ctx.py set off). Owner can reset this with: python3 .claude/agent-kit/ctx.py reset."
  fi
  exit 0
fi
echo "[agent-kit] session ${event}. Rules: AGENTS.md (approval gate, evidence states). Replies: at most 15 short lines, result first; after a change end with three one-sentence lines: Cause, Choice, Concept (pt: Causa / Escolha / Conceito)."
KITP="$(ak_kit)"; STD=docs/agents/standard; [ -d "$STD" ] || STD="$(cd "$here/../../standard" 2>/dev/null && pwd || echo docs/agents/standard)"
# The mandatory track (docs/agents/standard/TRACK.md). Printed on every start/resume (after a compaction the lean
# branch above prints a pointer instead: re-dumping it made the context refill and loop). Keep it at 5 lines.
cat <<TRACK
[agent-kit] MANDATORY TRACK — every task, in order; a stage may be N/A only with a reason:
  0 Boot (AGENTS.md + handoff) → 1 Brief (skill intent-compiler) → 2 Plan/G1 (session-preflight; spec/plan or systematic-debug)
  → 3 Owner "yes" (record it) → 4 Build in slices, test first → 5 Self-heal small in-scope failures WITHOUT asking (skill self-heal, sub-agent fixer-lite)
  → 6 Verify/G2 (evidence states) → 7 Push feature branch + watch CI in background (skill ci-monitor, sub-agent ci-watcher) → 8 Close (handoff, test list).
  Load the named skill before each stage (Skill tool). AGENTS.md overrides any skill. Detail: $STD/TRACK.md
  Before suggesting any PR/merge/branch action: python3 "$KITP/repo_state.py" (never ask for what is already done).
  Owner decisions: AskUserQuestion tool, never options in prose. Builds/E2E/Maestro: skill e2e-flow, e2e_preflight.py first.
TRACK
# Plugin install: nothing of the kit is in the project. Say where the files are, and carry the rules a repository
# without AGENTS.md would otherwise miss, so the owner never has to set anything up per repository.
if [ "$KITP" = "$here" ]; then
  echo "[agent-kit] Plugin mode, nothing installed in this repository; do not offer to install. Where a skill says .claude/agent-kit/ use $here/; docs/agents/standard/ is $STD/."
  [ -f AGENTS.md ] || { echo "[agent-kit] No AGENTS.md here: follow skill agent-kit (flows, interviews, fixes, device runs, study)."; }
fi
[ "$event" = startup ] && [ -f "$here/welcome.sh" ] && bash "$here/welcome.sh"
echo "$CANARY"
if git rev-parse --git-dir >/dev/null 2>&1; then
  echo "branch: $(git branch --show-current 2>/dev/null)  dirty files: $(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
  echo "last commits:"; git log --oneline -5 2>/dev/null | sed 's/^/  /'
fi
# Session state file: first match wins. Projects may list extra paths in .claude/handoff-paths (one per line).
candidates=()
for cfg in .claude/agent-kit/handoff-paths .claude/handoff-paths; do
  [ -f "$cfg" ] && while IFS= read -r p; do [ -n "$p" ] && candidates+=("$p"); done < "$cfg"
done
candidates+=(HANDOFF.md docs/agents/HANDOFF.md docs/HANDOFF.md)
for f in "${candidates[@]}"; do
  if [ -d "$f" ]; then
    newest=$(ls -t "$f"/*.md 2>/dev/null | head -1)
    [ -n "$newest" ] && { echo "newest handoff: $newest (open only if it is this task's)"; break; }
  elif [ -f "$f" ]; then
    echo "--- $f (first $HL lines, max $HB bytes; the rest only if needed) ---"; head -n "$HL" "$f" | head -c "$HB"; echo; break
  fi
done
if [ "$event" = "compact" ]; then
  echo "[agent-kit] Context was compacted. Re-check approvals recorded in the handoff before writing anything."
fi
exit 0
