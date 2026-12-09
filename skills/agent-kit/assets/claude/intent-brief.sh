#!/usr/bin/env bash
# agent-kit UserPromptSubmit hook: asks the agent to silently compile the owner's message into a
# brief (skill intent-compiler) before acting. Adds ~2 lines of context; skips approvals, tiny
# acknowledgements and slash commands. Never prints the owner's text back. Read-only, offline.
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/lib.sh"
ak_require_py
input="$(cat)"
printf '%s' "$input" | HERE="$here" KITP="$(ak_kit)" "$PY" -c '
import subprocess,os
import json,sys,re
try: d=json.load(sys.stdin) or {}
except Exception: sys.exit()
p=d.get("prompt","") or ""; sid=d.get("session_id","")
import unicodedata
t="".join(c for c in unicodedata.normalize("NFD",p.strip().lower()) if unicodedata.category(c)!="Mn")
if not t or t.startswith("/"): sys.exit()
acks={"ok","okay","sim","pode","pode sim","manda","manda ver","segue","yes","yep","go","go ahead","sure","beleza","fechado","isso","valeu","obrigado","obrigada","thanks","thank you","no","nao","si","vale","dale","claro","adelante","perfecto","perfeito","gracias","de acuerdo","combinado","ok pode","pode ir","hazlo","hagale"}
if t.strip(".!?, ") in acks or len(t)<4: sys.exit()
# Languages: en / pt / es (accents stripped). Order matters: first match wins.
MODES=[
 ("Fixer",    r"\b(bug|erro|error|quebr|crash|falha|falh|nao funciona|no funciona|doesn.?t work|not working|broke|broken|fix|regress|estranh|esquisit|rar[oa]\b|rompi|roto|travou|trav[ao]|congel|freez|stuck|fail)"),
 ("Status",   r"\b(como (ta|esta|vai|anda|va|estamos)|status|andamento|onde paramos|donde quedamos|where (are|were) we|how.s it going|progress|resumo|resumen|summary of)"),
 ("Continue", r"\b(continua|continue|segue|siga|sigue|seguimos|proximo passo|siguiente paso|next step|carry on|go on|retoma|resume)\b"),
 ("Auditor",  r"\b(audit|auditoria|auditar|e seguro|es seguro|is it safe|race condition|idempot|webhook|pagamento|pago|payment|cobranca|cobro|billing|vazamento|fuga|leak)"),
 ("Lens",     r"\b(mapeia|mapea|map out|analis|analyz|analyse|entender|entiende|understand|where is|onde fica|donde esta|divida tecnica|deuda tecnica|tech debt|explica|explain|investiga|investigate)"),
 ("Architect",r"\b(arquitetura|arquitectura|architecture|schema|migra|deploy|rollback|performance|rendimiento|desempenho|lent[oa]|slow|escala|scal|infra)"),
 ("Builder",  r"\b(adiciona|adicionar|agrega|agregar|anade|add\b|cria\b|criar|crea\b|crear|create|implementa|implement|constroi|construye|build\b|faz\b|fazer|haz\b|hacer|make\b|integra|integrate)"),
 ("Product",  r"\b(ideia|idea|queria|quero|quiero|quisiera|gostaria|seria bom|seria bueno|would like|i want|we need|precisamos|necesitamos|feature|funcionalidade|funcionalidad|tela|pantalla|screen|fluxo|flujo|flow)"),
]
mode="unknown"
for name,rx in MODES:
    if re.search(rx,t): mode=name; break
subprocess.Popen([sys.executable,os.environ["HERE"]+"/metrics.py","log","prompt","mode="+mode,"len=%d"%len(p),"session="+sid],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
extra=""
nmedia=len(re.findall(r"\[image( #?\d+)?\]",p,re.I))+len(re.findall(r"\S+\.(png|jpe?g|gif|webp|heic|mp4|mov|webm|mkv|m4v)\b",p,re.I))
if nmedia: extra+=f" Media attached ({nmedia}): use skill media-investigation; analyze every attachment, including any the owner did not mention, and cite those explicitly."
items=len(re.findall(r"(?m)^\s*(?:[-*\u2022]|\d+[.)])\s+\S",p))
if items>=3: extra+=f" The message lists {items} items: use skill triage (split, size, order; quick wins batched, large items get spec/plan options)."
REQ={
 "Fixer":["systematic-debug","test-driven-development","self-heal"],
 "Builder":["session-preflight","spec-driven-development","planning-and-task-breakdown","incremental-implementation","test-driven-development"],
 "Product":["session-guide","spec-driven-development"],
 "Architect":["session-preflight","security-core","api-and-interface-design","documentation-and-adrs"],
 "Auditor":["fundamentals-audit","security-core"],
 "Lens":["session-preflight"],
 "Status":["handoff"], "Continue":["handoff"],
}
here=os.environ["HERE"]
roots=[os.path.join(os.environ.get("CLAUDE_PROJECT_DIR") or ".",".claude","skills"),os.path.normpath(os.path.join(here,"..","..","..")),os.path.join(os.environ.get("CLAUDE_PLUGIN_ROOT") or "/nonexistent","skills")]
roots=[r for r in roots if os.path.isdir(r)]
have=lambda s: not roots or any(os.path.isfile(os.path.join(r,s,"SKILL.md")) for r in roots)
req=[s for s in REQ.get(mode,[]) if have(s)]
# Context control (ctx.py): at most MAX_SKILLS per prompt, each demanded once per session, none when the mode is
# off or compactions are looping. Re-demanding the same skills every prompt is what refilled the context.
brk=False
try:
    ctxpy=os.path.join(here,"ctx.py")
    r=subprocess.run([sys.executable,ctxpy,"skills",sid or "",",".join(req)],capture_output=True,text=True,timeout=5)
    if r.returncode==0: req=[x for x in r.stdout.strip().split(",") if x]
    else: req=req[:2]
    brk=subprocess.run([sys.executable,ctxpy,"breaker"],capture_output=True,text=True,timeout=5).returncode==0
except Exception: req=req[:2]
if re.search(r"\b((nova|uma|minha) ideia|ideia (de|para|pra)|novo (projeto|app|site|jogo)|(comecar|iniciar|desenvolver|criar) (um |uma )?(novo |nova )?(projeto|app|aplicativo|site|jogo)|(escrever|criar|montar) (um |uma |a )?(documentacao|documento|spec|especificacao|readme)|(new|an?) (idea|project) |idea for|start (a|an|the) (new )?(project|app)|write (a|the) (doc|document|spec|readme)|nueva idea|nuevo proyecto)",t): extra+=" New idea, document or project: run the interview first (skill agent-kit, flows A/B/C): one question at a time, at most 5, no code before the summary is confirmed."
if brk: extra+=" Compactions are looping: load NO skills and read no whole files; tell the owner to run /clear and continue from the state file."
if re.search(r"\b(pr|prs|pull request|merge|merg|branch|rebase|ramo|rama)\b",t): extra+=" The message touches PRs/branches/merges: run python3 "+os.environ.get("KITP",".claude/agent-kit")+"/repo_state.py before stating or suggesting anything about them."
if re.search(r"\b(e2e|maestro|playwright|detox|simulador|simulator|emulador|emulator|testflight|apk|eas build|build (do|of the|del) app|app build|fluxos? de teste|test flows?|testes? (falh|quebr)|tests? (fail|break))",t) and have("e2e-flow"): extra+=" Builds/E2E: follow skill e2e-flow (python3 "+os.environ.get("KITP",".claude/agent-kit")+"/e2e_preflight.py first; all requirements in one block; never an empty result)."
sk=", ".join(req)
if req: extra=f" MANDATORY TRACK (docs/agents/standard/TRACK.md): load these skills with the Skill tool before the stage they serve (not again if already loaded): {sk}. Failures inside an approved task: self-heal without asking; after a push: ci-monitor in the background."+extra
aud=""
try: aud=open(os.path.join(os.environ.get("CLAUDE_PROJECT_DIR") or ".",".claude","agent-kit","audience")).read().strip().lower()
except Exception: pass
if aud=="beginner": extra+=" Audience: beginner. Follow skill guide-for-beginners: plain words, no commands or jargon, you decide the technical details, one product question at a time, show results not code."
elif aud!="dev": extra+=" If the owner writes in everyday words (no code, paths or jargon), follow skill guide-for-beginners: plain language, no commands, you decide the technical details, ask only product questions, show results not code; if they write like a developer, stay terse."
print(f"[agent-kit] Before acting, silently compile the owner message into a brief (skill intent-compiler: goal, context from repo/handoff, acceptance, constraints, mode, skills, one blocking question at most). Likely mode: {mode}{" (no clear signal: infer it from the message and the repo)" if mode=="unknown" else ""}. Reply in at most 15 short lines; after a change end with Cause / Choice / Concept, one sentence each. Do not show the brief unless asked; restate only goal + acceptance in one line when non-trivial.{extra}")
'
exit 0
