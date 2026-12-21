# Changelog

## 1.18.0 — 2026-12-21
- **Canary reminder on every session event.** Why: the start hook reminded the canary only on `startup`, so after `/clear`, `/compact` or a resume nothing reminded the agent and it stopped using the form of address. The reminder now prints on `startup`, `resume`, `compact` and `clear` (not in `off` mode), and says to ask again when the conversation has none, as after `/clear`. The rule in `CANARY.md` is unchanged and the value is still never written anywhere.
- **The plugin is now `trilho` (display name Trilho).** Why: a plugin's name is permanent once it is in Claude's directory, and "agent-kit" was generic and close to another product's name. Install with `/plugin install trilho@agent-kit`; the marketplace keeps the name `agent-kit` and its new `renames` entry moves existing `agent-kit@agent-kit` installs to `trilho` on the next marketplace update. The repository, the core skill `agent-kit`, `.claude/agent-kit/` and the `AGENT_KIT_*` variables keep their names. The banner image and the brand kit in `docs/brand/` still say Agent Kit.
- **The Stop hook can run the project's own check.** Why: the evidence rule only looked for PASS / NOT RUN in the reply, so a turn could end "done" with a red build. Write one command in `.claude/agent-kit/check` (or `AGENT_KIT_CHECK_CMD`); when the turn changed files the hook runs it and sends the agent back once with the last 15 lines when it fails. Opt-in: no command, no check. A timeout (`AGENT_KIT_CHECK_TIMEOUT`, 180 s) is not a failure. This is the one rule that runs project code from a hook; it never touches the network itself.
- **Fewer skill descriptions in every session.** Why: Claude Code keeps a skill listing of about 1% of the context window; the kit's 54 descriptions were about 20k characters, so the least-used ones lost their text and stopped triggering. Ten `replica-*` steps after `replica-recon` and `reverse-engineer-anything` are now `disable-model-invocation: true` (the owner starts them with `/name`; each replica step already names the next). About 5k characters (26%) leave the listing. Done in `tools/sync_upstream_skills.py`, so a re-sync keeps it.
- **New skill `build-core`; Builder mode loads it instead of four long skills.** Why: "add a screen" made the hook demand `spec-driven-development`, `planning-and-task-breakdown`, `incremental-implementation` and `test-driven-development` across the session, about 51k characters that stay in context. `build-core` is the same loop in ~35 lines and opens the long skills only for large or unclear work. In the `lite` and `standard` profiles. Track, map and README updated.
- **Native deny rules for secret files.** Why: `action-guard` only sees Bash (`cat .env`); the Read tool opened `.env` and keys without any check. `settings.json` now carries `permissions.deny` for `.env`, `.env.local/.development/.production`, `*.pem`, `*.p8`, `*.jks`, `*.keystore` and SSH keys; the installer appends missing rules and never removes yours. `.env.example` stays readable. Plugins cannot ship permission rules, so plugin-only repos get them by running the installer with `--no-vendor`.
- **Plugin and vendored hooks no longer run twice.** Why: the README said "one or the other", but with both wired every hook ran twice (doubled session banner and context, two prompts for one command). When the project's settings wire the vendored hooks, the plugin's copy exits silently. `AGENT_KIT_DEDUPE=0` turns it off.
- **Canary and approval gate back in the skill itself.** Why: repositories without the old in-repo `AGENTS.md` (plugin only) never asked for the canary and edited without a "yes" whenever the request named the change, so the same owner got a strict session in one repo and a silent one in another. `agent-kit` SKILL.md now states the canary rule and waits for "yes" even when the request names the change; the startup hook no longer skips the canary for people who write in everyday words.
- **Ready for the Claude plugin directory.** README section "What it runs, stores and sends" (hooks are local and offline, the opt-in version check, the state folder, no telemetry); the two LinkedIn PDFs are no longer committed (binary files hold every version for a reviewer; `render.js` still makes them); skill count fixed to 54; `release.yml` also attaches the zip to a release created on github.com.

## 1.17.0 — 2026-12-16
- **`agent-kit`: a flow for every kind of session, each with an end.** Why: the build loop (spec → clean session → test first → review → simplify) gave better results, but sessions on bugs, design, security or a whole-project look had no set order and no clear finish.
  - New **Every session**: open with one *done when* line, one goal per session, close with evidence and `/clear`; continuation prompt once context passes half.
  - New **Build loop**: spec in `SPEC.md`, clean session, failing test first, then security and interface checks when they apply, `/code-review` before `/simplify`.
  - **D. Fixes** rewritten: a bug file per feature (`docs/bugs/<feature>.md`, deleted when every fix passes), when to fix in the same session or a fresh one, one cause per commit and one PR per bug file, and a second failure on the same defect means new information, not a new session.
  - New flows, each ending in a **Done when** line: H. Tests, I. Review and cleanup, J. Performance, K. Security, L. Interface (including generic "AI look"), M. Back-end and infra, N. Audit. G. Launch is unchanged.
- **Install in one step per app.** README: `npx skills add … --skill agent-kit` for Codex, Cursor and other agents; `agent-kit.zip` attached to each GitHub release for the Claude app and web (new `release.yml`, built on `v*` tags and checked against `VERSION`).

## 1.16.0 — 2026-12-15
- **Device runs fail fast, in one line.** Why: sessions spent 20–40 minutes on a suite that failed flow after flow for one cause the repo or the device already showed (a simulator in English while the flows read Portuguese texts, a renamed tab), then ended with only an error report; and a flow that ended on a tap reported PASS on the wrong screen.
  - `e2e_preflight.py`: **text selectors** are checked against the app's strings and translation files (FAIL for a literal the app no longer has; WARN for a pattern that matches nothing; texts the flows type themselves count); **final check**: a flow that ends on an action with no assertion after it is a FAIL (sub-flows excluded; `# diagnostic` marks a screenshot-only flow); `testID={`tab-${id}`}` now covers every `tab-*` id.
  - New `ci-device-lab/templates/scripts/device-preflight.sh` (iOS and Android): device up, language (`--locale`, `--set-locale`), app installed, app opens and stays up 6 s, Maestro answers. Seconds, one `PREFLIGHT OK|FAIL` line per check, exit 1 on the first FAIL. Wired into `e2e-ios.yml` (after install, with `--app` for a clean reinstall) and, through `run.sh`, into `e2e-android.yml` (`DEVICE`, `APP_ID`, `vars.E2E_LOCALE`).
  - Maestro `run.sh`: device preflight first (BLOCKED, exit 2, no flow run); `# diagnostic` flows report **EVIDENCE**, never PASS; the summary always says how many screenshots were kept, failing flows included.
  - `e2e-flow`: device preflight before the smoke flow; an environment FAIL is fixed once or reported in one line, never followed by the suite; rules "a flow proves its result", "screen change = flow change, in the same commit", "pin the device language"; the report always carries the screenshots taken. `maestro.md`: five new rows (every text fails at once → language; PASS on the wrong screen → no final assertion; iOS driver slow on hosted runners → `MAESTRO_DRIVER_STARTUP_TIMEOUT`; waiting on a short-lived id → wait on the selected tab; a word in the source that is not on screen → assert an id).

## 1.15.0 — 2026-12-10
- **New skill `native-ui-qa`**: a QA round for native mobile UI. Reference video compared frame by frame, one fixed format per item (symptom → cause at file:line → proof), failing test before the fix, neighbours checked after it, simulator proof, PASS/FAIL/BLOCKED/NOT RUN/N/A evidence. Adds a platform state matrix on top of `ux-check` (44 pt / 48 dp targets, VoiceOver and TalkBack, back-gesture conflicts, keyboard with a sheet open, data states) and hot spots that kept failing in real rounds (tab bar selection morph, sheets closing the drawer, splash inside the mount node, temporal dead zone on first tap). Why: QA rounds were redone because Maestro passes and contract tests did not see motion and platform details. Listed in the `standard` profile and in `00-MAP.md`.
- **`fundamentals-audit` made concrete**: findings written after each stage; critical flows classified as real route / mock only / none; test database separate from production; browser-exposed env var prefixes classified as public by design or secret; database policies (`USING (true)`, no caller-identity check) explained in one plain sentence each; "two identical requests together" asked for every limited resource; in-memory, Redis-with-expiry and cached-read locks flagged; report opens with the top 5 risks and ends with which fix to run first and why. Why: the old version named the five areas but left the checks to the agent, so audits varied run to run.

## 1.14.0 — 2026-12-09
- **`AGENTS.md` core of ~40 lines** (was ~100): work, reply, teach, project. The same file drives every tool; `CLAUDE.md` keeps only what is Claude-specific. Why: rules were repeated in both files and tools without hooks got the longest version.
- **Shorter replies, now checked.** The Stop gate used to ask for evidence per gate, a test list and the handoff, which made replies longer than the limit it lived next to. It now asks for one evidence line, and sends back a reply over 1.5x the limit (`AGENT_KIT_MAX_LINES`, default 15; `0` disables; code blocks do not count; skipped when the owner asks for detail). Why 1.5x: a Stop hook runs after the reply is shown, so a rewrite is read twice.
- **Learning lines** (behaviour change): a turn that changed files ends with Cause / Choice / Concept, one sentence each, in the owner's language; "go deeper" ("aprofunda") asks for a short lesson. `AGENT_KIT_LEARN_GATE=0` disables; off for the `beginner` audience.
- **Nothing to install per repository.** Skill `agent-kit` is now the way of working itself, on as soon as it loads, and no longer an installer (that moved to `INSTALL.md`). In plugin mode the hooks give the plugin's own paths (they pointed to `.claude/agent-kit/`, which does not exist there) and the welcome no longer offers to add files.
- **Interviews** for an idea, a document or a project: at most 5 questions, one at a time, before any code. **Study** flow: short lessons and a study board. `templates/PROMPT.pt-BR.md` carries the same rules to other accounts and tools.
- The limit and the learning lines are stated in the session banner and on each prompt, so plugin installs, which cannot set an output style, get them too.

## 1.13.1 — 2026-12-03
- **`ci-device-lab` `android-apk.yml`**: removed `android-actions/setup-android` v3, which fails on `ubuntu-latest` (ubuntu-26.04) with `Failed to find package 'tools'` before any build runs. The template now uses the Android SDK preinstalled on the hosted image (`ANDROID_HOME`) and fails early with a clear message if it is missing. Found running a Capacitor 8 app on ubuntu-26.04; troubleshooting row added.

## 1.13.0 — 2026-11-28
- **Compaction loops fixed, and now controllable** (`ctx.py`, one control point). Cause: after every compaction `session-context.sh compact` re-injected the whole track and told the agent to reload AGENTS.md, the handoff and the stage skills, and `intent-brief` demanded up to 5 skills (~15k tokens) on **every** prompt with no memory of what it had asked before. The context refilled within 2–3 turns, compacted again, and the cycle repeated ("Autocompact is thrashing").
  - **Modes** — `full` (old behaviour), `lean` (new default), `off`. Precedence: env `AGENT_KIT_CONTEXT` > `.claude/agent-kit/context` > `lean`. `python3 .claude/agent-kit/ctx.py status | set <mode> | reset`.
  - **Lean compaction**: after a compaction only branch, dirty count, the state-file path and "do not reload skills or files the summary covers". The track and commit list are printed on startup/resume only. The PreCompact hook also asks for a summary under ~1500 tokens.
  - **Skills demanded once**: at most `AGENT_KIT_MAX_SKILLS` (2) per prompt and each skill once per session (state outside the repo), never again after a compaction. `0` = none.
  - **Breaker**: `AGENT_KIT_BREAKER_N` (2) compactions within `AGENT_KIT_BREAKER_MIN` (15) minutes → hooks inject the bare minimum, demand no skills and tell the agent to ask the owner for `/clear`. Closed by `/clear`, a fresh start or `ctx.py reset`.
  - Handoff injection capped at `AGENT_KIT_HANDOFF_LINES` (40) / `AGENT_KIT_HANDOFF_BYTES` (3000).
  - New `SessionStart` matcher `clear` (plugin hooks and installed settings): `/clear` closes the breaker.
  - Tests cover lean compact, caps, dedupe, modes, handoff cap, breaker and `/clear`.

## 1.12.0 — 2026-11-15
- **Check before you suggest** (TRACK rule 5, AGENTS.md §1.7): `repo_state.py` shows what is really true — default branch, ahead/behind, unpushed commits, work already in the default branch by patch id (catches squash/rebase merges and "PR merged but newer commits are not"), the branch's PRs and all open PRs (via `gh`, or points to the GitHub MCP tools), remote branches already merged. Why: agents kept asking the owner to open or merge what was already done.
- **Decisions through AskUserQuestion** (rule 6, §1.8): approvals, choices and yes/no questions are asked with the tool (options, recommendation first); `guide-for-beginners` and `session-guide` updated; tools without it put a numbered list at the end.
- `track-gate` (Stop) now enforces both: a reply that suggests a PR/branch/merge action without any state check in the turn, or that ends with a prose decision instead of AskUserQuestion, is sent back once (with the evidence rule, combined into one message). Opt-outs: `AGENT_KIT_REPO_GATE=0`, `AGENT_KIT_ASK_GATE=0`. Logic moved to `track_gate.py`.
- **`e2e-flow` skill** + `maestro.md`: repo state → preflight → every requirement in one block (one AskUserQuestion) → build once → smoke → suite → read artifacts before any re-run → classify (selector / timing / state / data / env / app bug) → heal within budget → codify the fix → report, never empty.
- **`e2e_preflight.py`**: conflicts and markers, unpushed/behind commits, lockfile vs package.json, Node version, flow `appId` vs app config, flow `id:` selectors missing from source (`testID`/`accessibilityIdentifier`/…), missing `runFlow` files, template placeholders, text-vs-id selectors, workflow paths; NEEDS lists env vars and secrets by name. Exit 1 on FAIL.
- Maestro `run.sh` template: runs the preflight first; no report or zero flows = **BLOCKED** with the reason and the log tail (exit 3) instead of an empty summary; failing flows show their first error line; `LOG_TAIL=0` in the public E2E workflows.
- `intent-brief` hints `repo_state.py` when a message mentions PRs/branches/merges and `e2e-flow` for E2E/Maestro/simulator/build-of-the-app messages. Session banner, TRACK, templates, NO-HOOKS, 00-MAP, WORKFLOW, `ci-device-lab`, `self-heal` aligned. `e2e-flow` in `lite` and `standard` (15 / 29; `full` 52).

## 1.11.0 — 2026-11-12
- **First-meeting welcome** (`welcome.sh`, called by `session-context.sh` on startup): once per project per user (marker in the kit's state dir, never in the repo) the agent is told to greet in 3 lines, in the language of the person's first message, with one open question and no jargon. Detects `new` (empty folder → interview, then ASK the folder name and create it only after a yes), `adopt` (existing work → ask once to organize it with the installer) and `ready` (kit present → usual briefing). `AGENT_KIT_WELCOME=0` disables.
- **`guide-for-beginners` skill**: chat for people who do not code — plain words, the agent decides technical details, one product question at a time, results instead of code, small problems fixed silently, human progress stages instead of track numbers; switches to terse mode when the person writes like a developer.
- `intent-brief` adds a one-line audience reminder every message (so nothing depends on the person remembering); `.claude/agent-kit/audience` = `beginner` | `dev` | `auto` (default), written by `install.py --audience`. The canary question is skipped for people who write in everyday words.
- `standard/ONBOARDING.md`, `templates/claude-settings.beginner.json` (marketplace + plugin enabled in a committed project settings file), `NO-HOOKS` and `00-MAP` rows. Skill in `lite` and `standard` profiles (14 / 28; `full` 51).

## 1.10.0 — 2026-11-12
- **`replica-*` pack (11 skills)** from Jakeschincariol/replica-skill (MIT): recon → architect → design → build → backend → test → diff → entrepreneur → brand → launch → deploy, with their stdlib-only Python tools (kept side by side: they call each other by sibling path). Clean-room limits travel with them.
- **`reverse-engineer-anything`** from morluto/rea (MIT): the agent skill and its references plus `DISCLAIMER.md`; the REA MCP server is not bundled (`npx rea-agents setup`). Notice line states: authorized analysis only, approval gate applies.
- `tools/sync_upstream_skills.py` now takes `replica` / `rea` sources; all imports carry `LICENSE.txt` and the precedence notice. Both packs are `full`-profile only and skipped for `--public-ci` repos. `00-MAP` gets rows for them; tests check licence, notice, disclaimer and tool syntax.
- 50 skills in total.

## 1.9.0 — 2026-11-12
- **Mandatory track** (`standard/TRACK.md`): Boot → Brief → Plan → Owner "yes" → Build → Self-heal → Verify → Push + watch CI → Close, each stage naming the skill to load. Why: agents treated the rules as optional reading and skipped most of them.
  - `SessionStart` hook prints the track on startup, resume and after every compaction.
  - `intent-brief` names the skills to load for the detected mode (only those installed).
  - New `Stop` hook `track-gate.sh`: a turn that changed files (Edit/Write/commit) and ends without evidence states is sent back once to verify, self-heal and report. Honours `stop_hook_active`, ignores sub-agent lines, logs counts only, fails open; `AGENT_KIT_TRACK_GATE=0` disables.
  - `templates/CLAUDE.md` is now an operating contract (MUST list); `templates/AGENTS.md` gets §0b (track) and the self-heal pre-approval in §1. The installer prints a `hint` when an existing `AGENTS.md`/`CLAUDE.md` predates the track.
- **Self-heal** skill + playbook: small, reversible, in-scope defects (lint/type/tests broken by the change, simulator/emulator boot or crash, caches, busy ports, flaky steps, red CI on the feature branch) are fixed without stopping or asking; 2 attempts per cause; never by weakening tests. `SAFEGUARDS`, `MODES`, `WORKFLOW`, `systematic-debug` aligned.
- **CI monitor** skill + `ci_watch.py` (read-only `gh` poller: green / defect / infra re-run candidate / no runs / no gh).
- **Light-model sub-agents** in `agents/` (plugin) and `.claude/agents/` (vendored): `fixer-lite` and `ci-watcher`, both `model: haiku`.
- **17 skills imported from addyosmani/agent-skills (MIT)** via `tools/sync_upstream_skills.py`: spec, planning, incremental implementation, TDD, code review, simplification, git workflow, CI/CD, API design, frontend UI, browser testing, observability, shipping, deprecation, ADRs, source-driven and doubt-driven development. Each carries `LICENSE.txt`, a precedence notice (AGENTS.md wins) and its checklists inside the skill folder; overlapping upstream skills map to the kit's own.
- Profiles: `lite` 13, `standard` 27, `full` 38 skills.
- Repository: banner and social-preview image, README rewrite (enforcement table, FAQ, keywords), plugin keywords, `SECURITY.md`, bug/feature issue templates.
- Tests: track banner, required skills, Stop gate (block, evidence, no edits, commit, no loop, opt-out, fail open, no text echo), sub-agents installed on the light model, `ci_watch.py` with a fake `gh`, imported-skill licence/notice/links.

## 1.8.0 — 2026-11-09
- `media-investigation` skill: when the owner attaches media, the agent reads all of it (video via `scripts/frames.py` + ffmpeg: frame grid, timestamps), answers the question, then reports extra findings in a separate block (SEEN vs INFERRED, severity, evidence, max 7), read-only until approved; privacy and budget limits. Media the owner attached but did not mention is analyzed anyway and cited explicitly.
- `triage` skill: several asks at once become a prioritized list (risk first, quick wins batched by area, large items get 2–3 spec/plan options, parked items with their blocking question).
- `intent-brief` hook: hints `media-investigation` when images/videos are attached (`[Image #N]` or media paths) and `triage` when the message lists 3+ items; counts only, never echoes text.
- Both skills are in the `lite` and `standard` profiles.
- From the owner's git history (rework hotspots, translation churn, reverts of stray files, device QA rounds):
  - `hotspots.py`: files with many fix commits (translations excluded as noise); a hotspot gets a regression test before another patch. Wired into `session-preflight` and `triage`.
  - `i18n_parity.py`: missing/extra translation keys across JSON locales (exit 1, never prints values). Wired into `ux-check` and `session-preflight`.
  - `triage` QA-round mode: stable IDs `R<round>.<n>`, retest and occurrence counters, second occurrence → `systematic-debug`, fixes grouped by shared cause.
  - `pr-gate` PreToolUse hook: runs the repo's PR checker on the body before an agent opens/edits a PR (GitHub MCP or `gh pr create/edit --body-file`); hard failures block, warnings pass, no checker → allow. `--pr-quality local` is now enforced, not advisory.
  - `CANARY.md`: choose a word that appears nowhere in the repos; the agent may check once and suggest another.
  - `hotspots.py` warns on shallow clones (cloud sessions) instead of under-counting silently.
  - Tests: README must list every skill; lite count follows `profiles.json`.
  - `pr_quality.py`: new "Generated / synced files" area (native sync output, Pods, build output, Xcode user state).

## 1.7.1 — 2026-11-08
- Tests: the tamper check now flips a bit instead of writing a fixed byte (it missed the tamper ~1 in 256 runs, which is what failed CI the second time); background-logging checks wait for the event instead of a fixed `sleep 1`.
- Fix: the kit's CI failed because the `actionlint` container ships `shellcheck` and flagged the shell inside the templates (my local run had no shellcheck). `ls | head` / unquoted globs / unquoted `$KID` in the iOS templates now use `find` and quotes; the CI guard loop no longer uses `ls | grep`. `actionlint` + `shellcheck` is clean on every template. CONTRIBUTING: run actionlint with shellcheck installed.

## 1.5.0 — 2026-11-08
- **Measure:** `metrics.py` logs counts only (sessions, prompts and likely mode, compactions, peak context, baton offers) to `~/.local/state/agent-kit/` — never prompt text; `metrics.py report` adds a git rework signal (files with ≥ 3 fix commits). `AGENT_KIT_METRICS=0` disables.
- **Hook integrity:** `verify.py` compares kit files with the install manifest; the SessionStart hook warns when hooks changed; optional `--with-guard` CI workflow fails PRs that change hooks outside the installer and checks hooks stay offline; CODEOWNERS hint.
- **Single source of truth:** `.claude/agent-kit/overrides` (`NAME.md=path`) marks a generic standard doc as overridden by the project's own, with a banner.
- **Kit CI:** `tests/run.sh` (syntax, JSON/YAML, frontmatter, versions, installer idempotency/overrides/guard, hooks, metrics privacy, verify, encryption, personal-data guard) + `ci` workflow with actionlint.
- Fixes: installer now ships `.py` assets; SessionStart hook resolves its folder before changing directory.

## 1.4.0 — 2026-11-08
- `intent-compiler` skill: the owner's plain message is compiled, invisibly, into a brief (goal, repo context, acceptance, constraints, mode, skills, ≤ 1 question) before acting; rubric with examples.
- `intent-brief` UserPromptSubmit hook: one-line reminder with a likely mode; silent for approvals, short acks and slash commands; never echoes the owner's text.
- Installer merges each hook command individually (a new hook on an existing event is no longer skipped).

## 1.3.0 — 2026-11-08
- `session-guide` skill + `standard/CONVERSATION.md`: the agent leads sessions from plain talk (briefing, goal + acceptance restatement, one question at a time, agenda, parking lot).
- `baton-pass` skill: self-contained continuation prompt for any IDE/model/platform; never includes secrets or the canary.
- Statusline now shows weekly/5-hour plan usage and caches it; new `UserPromptSubmit` hook `usage-guard` asks the agent to offer a baton at weekly ≥ 85 % (5-hour ≥ 90 %), once per level per session (`AGENT_KIT_BATON_PCT` to tune).

## 1.2.0 — 2026-11-08
- New skill `ci-device-lab`: GitHub Actions device lab for people without a Mac or spare devices — Android APK (Expo prebuild, React Native, Capacitor, native), iOS simulator build, Maestro E2E on emulator and simulator, Expo OTA, EAS build (cloud or `--local`), TestFlight without EAS; private-source + public-CI layout, read-only checkout script, AES-256-GCM artifact encryption, secret list by name, hardening checklist, owner-order guards on real builds.

## 1.1.0 — 2026-11-08
- Packaged as a Claude Code plugin + marketplace (`.claude-plugin/`), skills under `skills/`, plugin hooks in `hooks/hooks.json`.
- Security & performance skills: `security-core`, `identity-session`, `data-privacy`, `supply-chain`, `performance-core`, `platform-security`.
- Compaction: `autoCompactWindow` 200k (+ `CLAUDE_CODE_AUTO_COMPACT_WINDOW` fallback) replaces the percentage override; statusline shows context use and asks for a handoff from 70 %.
- Canary: form of address given by the owner at the start of each session; preserved through compaction; never stored.
- Installer rewritten in Python: hash manifest for safe re-installs, settings merge, `--no-vendor`, `--dry-run`.
- Removed all project-specific references.

## 1.0.0 — 2026-11-08
- Initial standard: AGENTS.md template, standard docs, caveman output style, SessionStart/PreCompact hooks, six workflow skills.
