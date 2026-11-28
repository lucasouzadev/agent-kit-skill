#!/usr/bin/env bash
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/lib.sh"
ak_require_py
input=""; [ -t 0 ] || input="$(cat 2>/dev/null)"
eval "$(printf '%s' "$input" | "$PY" -c 'import json,sys
try: d=json.load(sys.stdin)
except Exception: d={}
print("trig=%s sid=%s" % (d.get("trigger","?"), d.get("session_id","")))' 2>/dev/null)"
( "$PY" "$here/metrics.py" log precompact trigger="${trig:-?}" session="${sid:-}" >/dev/null 2>&1 & )
# Count this compaction: the breaker (ctx.py) opens when they come too fast. Synchronous and tiny, so the
# SessionStart(compact) hook that follows already sees it.
"$PY" "$here/ctx.py" compaction >/dev/null 2>&1
# agent-kit: stdout becomes instructions for the compaction summary. Read-only.
cat <<'TXT'
Compaction instructions (agent-kit): keep the ACTIVE STATE, not the chat history.
Preserve verbatim: the goal; every owner approval with date and exact scope; decisions and why;
files touched; commands run with their real results (PASS/FAIL/BLOCKED/NOT RUN); open risks;
pending owner decisions; the exact next step; branch/PR/SHA; the owner's form of
address given in this session (canary — conversation only, never written to files). Drop exploration dead-ends,
pasted file contents and long logs (keep only the failing lines). If the session state file
(HANDOFF) is stale, the first action after compaction is to replace it.
TXT
if [ "$("$PY" "$here/ctx.py" mode 2>/dev/null)" != full ]; then
  echo "Keep the summary under ~1500 tokens: state and pointers (paths, SHAs), never file contents."
fi
if "$PY" "$here/ctx.py" breaker >/dev/null 2>&1; then
  echo "WARNING: compactions are coming back-to-back (the context refills right after each one). Make the summary as short as possible and include: 'do not reload skills or whole files; tell the owner to /clear and continue from the state file'."
fi
exit 0
