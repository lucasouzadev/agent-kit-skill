#!/usr/bin/env bash
# agent-kit Stop hook. Sends the agent back ONCE (never loops: honours stop_hook_active) when the turn
# ends with one of these, all checked from the transcript of this turn only:
#  1. evidence: files changed (Edit/Write/MultiEdit/NotebookEdit or git commit) but the final reply has
#     no evidence state (PASS / FAIL / BLOCKED / NOT RUN / N/A)            AGENT_KIT_TRACK_GATE=0 disables
#  2. repo state: the reply suggests opening/merging/closing a PR or creating/deleting/rebasing a branch
#     but nothing in the turn looked at the real state (git fetch/log/branch, gh pr, repo_state.py,
#     GitHub tools)                                                            AGENT_KIT_REPO_GATE=0 disables
#  3. ask: the reply ends with a decision for the owner written as prose (options, "want me to…?")
#     instead of the AskUserQuestion tool                                      AGENT_KIT_ASK_GATE=0 disables
#  4. learn: files changed but the reply lacks the three learning lines (Cause / Choice / Concept, or
#     Causa / Escolha / Conceito); skipped for the beginner audience          AGENT_KIT_LEARN_GATE=0 disables
#  5. length: the reply is over 1.5x AGENT_KIT_MAX_LINES (default 15; code blocks do not count) and the
#     owner did not ask for detail                                            AGENT_KIT_MAX_LINES=0 disables
#  0. check: files changed and the project names a check command (AGENT_KIT_CHECK_CMD, or the first line of
#     .claude/agent-kit/check) that exits non-zero; the agent gets its last 15 lines. Opt-in: no command, no
#     check. AGENT_KIT_CHECK_TIMEOUT (default 180 s; a timeout is not a failure)   AGENT_KIT_CHECK_GATE=0 disables
# Logs counts, never text. Offline, except that rule 0 runs the project's own check command.
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/lib.sh"
ak_require_py
input=""; [ -t 0 ] || input="$(cat 2>/dev/null)"
printf '%s' "$input" | HERE="$here" KITP="$(ak_kit)" "$PY" "$here/track_gate.py"
exit 0
