#!/usr/bin/env python3
"""agent-kit Stop hook logic (called by track-gate.sh). See track-gate.sh for the rules."""
import json, os, re, subprocess, sys
try: d = json.load(sys.stdin) or {}
except Exception: sys.exit()
if d.get("stop_hook_active"): sys.exit()
path = d.get("transcript_path") or ""
if not path or not os.path.isfile(path): sys.exit()
recs = []
try:
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            try: r = json.loads(line)
            except Exception: continue
            if isinstance(r, dict) and not r.get("isSidechain"): recs.append(r)
except Exception: sys.exit()

def blocks(r):
    c = (r.get("message") or {}).get("content")
    if isinstance(c, str): return [{"type": "text", "text": c}]
    return c if isinstance(c, list) else []

def real_user(r):
    if r.get("type") != "user" or r.get("isMeta"): return False
    b = blocks(r)
    return bool(b) and not any(x.get("type") == "tool_result" for x in b if isinstance(x, dict))

def max_lines():
    try: return max(0, int(os.environ.get("AGENT_KIT_MAX_LINES", "15")))
    except ValueError: return 15

def screen_lines(text):
    """Lines as read: prose wrapped at 100 characters; blank lines and fenced code do not count."""
    n, fence = 0, False
    for l in text.splitlines():
        l = l.strip()
        if l.startswith("```"): fence = not fence; continue
        if l and not fence: n += -(-len(l) // 100)
    return n

def audience():
    try: return open(os.path.join(os.environ.get("CLAUDE_PROJECT_DIR") or ".", ".claude", "agent-kit", "audience"), encoding="utf-8").read().strip().lower()
    except Exception: return ""

DETAIL = re.compile(r"\b(aprofund\w*|detalhad\w*|em detalhes?|explica|explique|explicar|passo a passo|relat[oó]rio completo|go deeper|in depth|in detail|detailed|explain|step by step|full report|profundiz\w*|detallad\w*)\b", re.I)
# Three learning lines after a change (AGENTS.md section 3): label at the start of a line, any of the kit's languages.
LEARN = [re.compile(r"(?mi)^[\s>*_-]*(" + w + r")[*_]*\s*:") for w in ("causa|cause", "escolha|choice|elecci[oó]n", "conceito|concept|concepto")]

start = max((i for i, r in enumerate(recs) if real_user(r)), default=-1)
turn = [r for r in recs[start + 1:] if r.get("type") == "assistant"]
EDIT = {"Edit", "Write", "MultiEdit", "NotebookEdit"}
edited, last_text, cmds, names = False, "", [], []
for r in turn:
    for b in blocks(r):
        if not isinstance(b, dict): continue
        if b.get("type") == "tool_use":
            n = b.get("name", ""); cmd = str((b.get("input") or {}).get("command", ""))
            names.append(n); cmds.append(cmd)
            if n in EDIT or (n == "Bash" and re.search(r"\bgit\s+commit\b", cmd)): edited = True
            last_text = ""
        elif b.get("type") == "text":
            last_text += b.get("text", "") + "\n"
last_text = d.get("last_assistant_message") or last_text
env = os.environ.get
reasons, rules = [], []

def check_cmd():
    """The project's fast check (lint, types, unit tests): AGENT_KIT_CHECK_CMD, or the first line of
    .claude/agent-kit/check that is not blank or a comment. None = no check configured (opt-in)."""
    c = (env("AGENT_KIT_CHECK_CMD") or "").strip()
    if c: return c
    try:
        for l in open(os.path.join(env("CLAUDE_PROJECT_DIR") or ".", ".claude", "agent-kit", "check"), encoding="utf-8"):
            l = l.strip()
            if l and not l.startswith("#"): return l
    except OSError: pass
    return None

# 0. check: files changed and the project has a check command -> run it. A failure sends the agent back with
# the last lines of the output, so "done" rests on a check that ran, not on the words in the reply.
# A timeout or a check that cannot start is not a failure: the evidence rule below still applies.
cmd = check_cmd() if edited and env("AGENT_KIT_CHECK_GATE", "1") != "0" else None
if cmd:
    try: tmo = max(1, int(env("AGENT_KIT_CHECK_TIMEOUT", "180")))
    except ValueError: tmo = 180
    try:
        r = subprocess.run(cmd, shell=True, cwd=env("CLAUDE_PROJECT_DIR") or ".", capture_output=True, text=True,
                           timeout=tmo, stdin=subprocess.DEVNULL)
        if r.returncode != 0:
            out = [l for l in ((r.stdout or "") + (r.stderr or "")).splitlines() if l.strip()][-15:]
            tail_out = "\n".join(l[:200] for l in out)[-1500:]
            rules.append("check")
            reasons.append(f"The project check failed after your changes (`{cmd}` -> exit {r.returncode}). Fix the cause inside the approved "
                           "scope (skill self-heal, sub-agent fixer-lite), run it again and report it as one evidence line. Never weaken or "
                           "skip a test to make it pass. Last lines:\n" + tail_out)
    except Exception: pass
if env("AGENT_KIT_TRACK_GATE", "1") != "0" and edited and not re.search(r"\b(PASS|FAIL|BLOCKED|NOT RUN|N/A)\b", last_text):
    rules.append("evidence")
    reasons.append("You changed files this turn but the reply has no evidence states. Run the canonical checks; fix small in-scope failures yourself "
                   "(skill self-heal, sub-agent fixer-lite) without asking; pushed? watch CI (skill ci-monitor). Add ONE evidence line: PASS / FAIL / BLOCKED / NOT RUN / N/A "
                   "with the command or the reason. Test lists go to the PR or the handoff, not to the reply.")
if env("AGENT_KIT_LEARN_GATE", "1") != "0" and edited and audience() != "beginner" and not all(rx.search(last_text) for rx in LEARN):
    rules.append("learn")
    reasons.append("You changed files but did not teach the owner why. End with three lines, one sentence each, labels in the owner's language "
                   "(pt: Causa / Escolha / Conceito): Cause: what was wrong or needed. Choice: what you did, what you rejected and why. Concept: the idea worth learning.")
REPO_ACT = re.compile(r"\b(abr[aei]r?|abra|cri[ae]r?|fech[ae]r?|merg\w*|fa[cç]a o merge|delet\w*|apag\w*|exclu\w*|rebase\w*|open|create|close|merge|delete|rebase|crea[r]?|cierr\w*|borr\w*)\b[^.\n?]{0,60}\b(PR|PRs|pull request|branch|branches|merge|ramo|rama)\b", re.I)
LOOKED = re.compile(r"\bgit\s+(fetch|log|branch|status|ls-remote|cherry|rev-list|show-branch)\b|\bgh\s+(pr|api|run|repo)\b|repo_state\.py")
looked = any(LOOKED.search(c) for c in cmds) or any("github" in n.lower() for n in names)
if env("AGENT_KIT_REPO_GATE", "1") != "0" and REPO_ACT.search(last_text) and not looked:
    rules.append("repo")
    reasons.append("Your reply suggests a PR/branch/merge action but this turn never checked the real repository state. Run "
                   f"`python3 {os.environ.get('KITP') or '.claude/agent-kit'}/repo_state.py` (or git fetch + gh pr list / the GitHub MCP list_pull_requests), then rewrite the "
                   "suggestion from the facts: never ask the owner to do what is already done (merged PR, existing branch, open PR).")
tail = last_text.strip()[-500:]
ASKY = re.compile(r"(quer que eu|voc[eê] prefere|prefere|devo |posso (seguir|abrir|fazer|criar)|qual (das|op[cç][aã]o|voc[eê])|escolh|do you want|want me to|should i|shall i|would you like|which (one|option)|do you prefer|¿?quieres|prefieres|te parece)", re.I)
OPTIONS = re.compile(r"(?m)^\s*(\d+[.)]|[A-D][).:]|[-*]\s+\*\*(op[cç][aã]o|option)|op[cç][aã]o [A-D1-4]|option [A-D1-4])", re.I)
asked = "AskUserQuestion" in names
if env("AGENT_KIT_ASK_GATE", "1") != "0" and not asked and "?" in tail and (ASKY.search(tail) or (OPTIONS.search(last_text) and "?" in tail)):
    rules.append("ask")
    reasons.append("You end with a decision for the owner written as prose. Ask it with the AskUserQuestion tool instead (1-4 questions, 2-4 options each, "
                   "recommended option first with '(Recommended)', short self-contained wording) so the owner answers with one click and nothing stays buried in the chat. "
                   "Open questions with no options ('what do you want to build?') may stay as text.")
LIMIT = max_lines()
asked_detail = start >= 0 and DETAIL.search(" ".join(b.get("text", "") for b in blocks(recs[start]) if isinstance(b, dict)))
size = screen_lines(last_text)
# A Stop hook runs after the reply is on screen, so a rewrite makes the owner read twice: only a reply well past
# the limit (1.5x) is sent back. The limit itself is stated up front by the session banner and intent-brief.
if LIMIT and size > LIMIT * 1.5 and not asked_detail:
    rules.append("length")
    reasons.append(f"The reply is about {size} lines; the limit is {LIMIT}. Rewrite it: result, one evidence line, what the owner must test or decide"
                   + (", the three learning lines" if edited else "") + ". Keep every failure, risk and untested item; move the rest to the PR, the handoff or a file and link it.")
if not reasons: sys.exit()
try:
    subprocess.Popen([sys.executable, os.path.join(os.environ.get("HERE", "."), "metrics.py"), "log", "trackgate", "decision=block", "rules=" + "+".join(rules), "session=" + str(d.get("session_id", ""))], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
except Exception: pass
print(json.dumps({"decision": "block", "reason": "agent-kit track: " + " ".join(f"({i + 1}) {r}" for i, r in enumerate(reasons))}))
