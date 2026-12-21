# agent-kit hooks: shared helpers (sourced; never run directly).
# Finds a working Python 3 (python3, python). Hooks fail OPEN when it is missing, but the session
# banner says so, because without Python the approval-gate hook and the brief reminder are inactive.
PY=""
for _c in python3 python; do
  if command -v "$_c" >/dev/null 2>&1 && "$_c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1; then PY="$_c"; break; fi
done
unset _c
# Plugin and vendored hooks both wired: the project copy runs and the plugin's copy steps aside, so no hook
# runs twice (doubled banners and context, two prompts for one command). Only when the project's own settings
# register the vendored hooks; a project copy with no hooks wired (installed with --no-vendor) keeps the plugin's.
ak_vendored_wired() {
  local d="${CLAUDE_PROJECT_DIR:-.}/.claude"
  [ -f "$d/agent-kit/lib.sh" ] || return 1
  [ "$(cd "$d/agent-kit" 2>/dev/null && pwd)" = "${here:-}" ] && return 1
  grep -qs 'agent-kit/session-context.sh' "$d/settings.json" "$d/settings.local.json"
}
if [ "${AGENT_KIT_DEDUPE:-1}" != 0 ] && ak_vendored_wired; then
  [ -t 0 ] || cat >/dev/null 2>&1
  exit 0
fi
ak_require_py() {
  [ -n "$PY" ] && return 0
  [ -t 0 ] || cat >/dev/null 2>&1
  echo "[agent-kit] Python 3 not found: this hook is inactive (install Python 3; on Windows use Git Bash or WSL)." >&2
  exit 0
}
# Path prefix of the kit's scripts as the agent should call them: the project's copy, or the plugin's own folder.
ak_kit() { if [ -f "${CLAUDE_PROJECT_DIR:-.}/.claude/agent-kit/lib.sh" ]; then echo ".claude/agent-kit"; else echo "$here"; fi; }
