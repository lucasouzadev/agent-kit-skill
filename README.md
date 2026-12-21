<p align="center">
  <img src="docs/assets/banner.png" alt="Agent Kit — a mandatory, hook-enforced work track for AI coding agents: Boot, Brief, Plan, Approve, Build, Self-heal, Verify, Watch CI, Close" width="100%">
</p>

<p align="center">
  <a href="https://github.com/lucasouzadev/agent-kit-skill/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/lucasouzadev/agent-kit-skill/actions/workflows/ci.yml/badge.svg"></a>
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-blue.svg"></a>
  <a href="CHANGELOG.md"><img alt="Version" src="https://img.shields.io/badge/version-1.18.0-orange.svg"></a>
  <img alt="Claude Code plugin" src="https://img.shields.io/badge/Claude%20Code-plugin-d97757.svg">
  <img alt="Agent Skills" src="https://img.shields.io/badge/Agent%20Skills-55-6b5bff.svg">
  <img alt="Works with AGENTS.md" src="https://img.shields.io/badge/AGENTS.md-compatible-2ea44f.svg">
  <img alt="Codex · Cursor" src="https://img.shields.io/badge/Codex%20%C2%B7%20Cursor-supported-555.svg">
</p>

# Trilho

*Formerly Agent Kit. The Claude Code plugin is `trilho`; the repository, the core skill `agent-kit` and the `.claude/agent-kit/` folder keep their names.*

**Just talk, it codes.** A mandatory, hook-enforced work track for AI coding agents — Claude Code, Codex, Cursor and any tool that reads `AGENTS.md`. Packaged as a Claude Code plugin and as plain [Agent Skills](https://agentskills.io), installable into any repository with one command.

Agents ignore rules they only *read about*. Trilho turns the rules into a **track** that hooks print, check and enforce; lets the agent **fix small defects on its own** (simulator crashed, cache stale, test broken by its own change) instead of stopping to ask; and **watches CI in the background on a light model** so "pushed" becomes "green".

Distilled from production repositories (web + BaaS, React Native/Expo, native iOS/Android, public CI) where agents work daily, and generalized for any stack.

**Contents:** [Why](#why) · [The track](#the-mandatory-track) · [How it is enforced](#how-it-is-enforced) · [Self-heal & CI watch](#self-heal-and-ci-watch-on-a-light-model) · [Install](#install) · [Skills](#skills) · [Docs](#standard-docs) · [FAQ](#faq) · [Contributing](#contributing)

## Why
- **Agents skip the process.** A long `CLAUDE.md` is read once and forgotten; skills are "suggestions". → A short track, injected on every session start (not re-dumped after compactions: lean by default, `ctx.py` to tune, breaker against compaction loops), with the required skills named per task and a gate at the end of each turn.
- **Agents stop for trivia.** "The simulator crashed, may I restart it?" ten times a session. → A pre-approved **self-heal envelope**: small, reversible, in-scope defects are fixed without asking, delegated to a cheaper model.
- **"Done" without proof; red PRs left behind.** → Evidence states (PASS / FAIL / BLOCKED / NOT RUN / N/A) and a background **CI watcher** after every push.
- **Boot cost and noise.** → ~40-line `AGENTS.md`, everything else on demand; replies of at most 15 lines; early, lossless compaction.

## The mandatory track

| # | Stage | Required skill(s) |
|---|---|---|
| 0 | Boot — `AGENTS.md` + handoff, `git fetch` | `session-guide` |
| 1 | Brief — goal, acceptance, constraints, mode | `intent-compiler` (+ `triage`, `media-investigation`) |
| 2 | Plan — surface, risks, tests first (QUALITY-G1) | `session-preflight`, `build-core` (long spec/plan skills for large work) / `systematic-debug` |
| 3 | Owner "yes" — recorded in the handoff | — |
| 4 | Build in thin slices, test first | `build-core` (long `incremental-implementation`, `test-driven-development` when needed) |
| 5 | **Self-heal** small in-scope failures, no question | `self-heal` → sub-agent `fixer-lite` (light model) |
| 6 | Verify — evidence states (QUALITY-G2) | `code-review-and-quality`, `pr-quality` |
| 7 | **Push + watch CI** in the background | `ci-monitor` → sub-agent `ci-watcher` (light model) |
| 8 | Close — test list, handoff | `handoff` |

Full text: [`TRACK.md`](skills/agent-kit/standard/TRACK.md). `AGENTS.md` overrides every skill, including imported ones.

## How it is enforced

| Layer | Mechanism | What it does |
|---|---|---|
| Always loaded | `AGENTS.md` (~40 lines, the same for every tool) | The track and the self-heal pre-approval are in the entry points every agent and sub-agent loads |
| `SessionStart` hook | `session-context.sh` | Prints branch, commits, handoff **and the track** on startup and resume; after a compaction only a lean pointer (see `ctx.py`) |
| `UserPromptSubmit` hook | `intent-brief.sh` | Detects the mode (en/pt/es) and names the **skills to load before acting** (only those installed) |
| `PreToolUse` hooks | `action-guard.sh`, `pr-gate.sh` | Asks before pushes to main, deploys, store builds, destructive SQL, secret reads; blocks PRs whose body fails the quality check |
| `Stop` hook | `track-gate.sh` | Sends the turn back once (never loops) when it changed files without **evidence states**, suggested a **PR/branch/merge action without checking the repository** (`repo_state.py`), ended with a **decision in prose instead of AskUserQuestion**, changed files without the **learning lines**, or ran **far past the 15-line limit** |
| Sub-agents | `fixer-lite`, `ci-watcher` (`model: haiku`) | Mechanical heals and CI watching run on a light model, in the background |
| Other tools | `NO-HOOKS.md`, Cursor rule | The same duties, done by hand |

## Self-heal and CI watch on a light model
- **Heal, don't ask:** lint/type/test failures caused by the change, iOS simulator / Android emulator that won't boot or crashes, Metro/Gradle/Pods/DerivedData caches, busy ports, flaky steps, red CI on the feature branch. Playbook: [`self-heal/playbook.md`](skills/self-heal/playbook.md).
- **Never as a heal:** skipping or weakening tests, `--no-verify`, secrets, production, migrations, releases, the default branch, force-push. Max **2 attempts per cause**, then stop and report.
- **CI:** after every push the main agent starts `ci-watcher` in the background; it runs [`ci_watch.py`](skills/agent-kit/assets/claude/ci_watch.py) (read-only, via `gh`), classifies failures as *infra* (re-run candidate) or *defect* (fix on the same feature branch), and replies `CI: PASS|FAIL|BLOCKED|NOT RUN <url>`.
- Change the light model in `.claude/agents/*.md` (`haiku`, `sonnet` or `inherit`).

## Install

**Once per account or machine, never per repository.**

| Where | What to do once | Automatic checks (hooks) |
|---|---|---|
| Claude Code on your computer | install the plugin below at user scope (the default) | yes |
| Claude app and web (and cloud sessions) | download `agent-kit.zip` from the [latest release](https://github.com/lucasouzadev/agent-kit-skill/releases/latest) and upload it in the app's skills settings | no |
| Codex, Cursor and other agents | `npx skills add lucasouzadev/agent-kit-skill --skill agent-kit` (asks which agents; add `-g` for every project) | no |
| Anything else | paste [`PROMPT.pt-BR.md`](skills/agent-kit/templates/PROMPT.pt-BR.md) in the global or custom instructions | no |

Cloud sessions do not load plugins from your machine. Writing the kit into a repository is optional and only worth it when a team or a cloud session must run the hooks.


### As a Claude Code plugin
```
/plugin marketplace add lucasouzadev/agent-kit-skill
/plugin install trilho@agent-kit
```
That is all: it works in every repository, with nothing added to them. Installed it before the rename as `agent-kit@agent-kit`? Run `/plugin marketplace update agent-kit` and Claude Code moves it to `trilho` by itself. New versions arrive with `/plugin marketplace update agent-kit` (or automatically, if auto-update is on for this marketplace).

### In other agents (Codex, Cursor, OpenCode…)
```bash
npx skills add lucasouzadev/agent-kit-skill --skill agent-kit        # this project
npx skills add lucasouzadev/agent-kit-skill --skill agent-kit -g     # every project
```
Uses the open [`skills`](https://github.com/vercel-labs/skills) CLI (Node 22+). Leave out `--skill` to pick other skills from this repository. Run it again to update.

### In the Claude app and on the web
Download `agent-kit.zip` from the [latest release](https://github.com/lucasouzadev/agent-kit-skill/releases/latest), then upload it in the app's skills settings. To update, upload the new zip over the old skill. Each `v*` tag builds the zip (`.github/workflows/release.yml`).

### Optional: written into a repository (teams, hooks in cloud sessions)
```bash
git clone https://github.com/lucasouzadev/agent-kit-skill
python3 agent-kit-skill/skills/agent-kit/scripts/install.py /path/to/repo --dry-run
python3 agent-kit-skill/skills/agent-kit/scripts/install.py /path/to/repo          # --public-ci for public CI repos
grep -rn '{{' /path/to/repo/AGENTS.md                                               # fill placeholders
```
Use **either** the plugin hooks or the vendored hooks in a repo, not both (when both are wired, the plugin's copy steps aside; `AGENT_KIT_DEDUPE=0` turns that off). Options: `--profile lite|standard|full` · `--pr-quality local|ci` · `--cursor` · `--with-guard` · `.claude/agent-kit/overrides` · `.claude/agent-kit/skip-skills`. Re-running updates only files the kit wrote and you did not edit (hash manifest); existing `AGENTS.md`/`CLAUDE.md` are kept and the installer prints a `hint` to merge the track sections.

**Upgrading from ≤ 1.8?** Re-run the installer (hooks, docs, sub-agents and skills refresh), then merge §1–§3 into your `AGENTS.md` from [`templates/`](skills/agent-kit/templates/).

## Skills

**Workflow & session (kit)**
| Skill | Role |
|---|---|
| `skills/agent-kit/` | the way of working, on as soon as it loads: interviews for ideas, documents and projects, fixes, device runs, study; also holds `templates/`, `standard/`, hooks and the optional installer (`INSTALL.md`) |
| `skills/self-heal` | fix small in-scope defects without stopping or asking; simulator/emulator/cache playbook; delegates to `fixer-lite` |
| `skills/e2e-flow` | one flow for builds/E2E/Maestro: repo preflight (`e2e_preflight.py`: stale ids and texts, flows that end without a check), device preflight in seconds (language, app opens), all requirements up front, smoke before suite, read artifacts before re-running, classify, codify the fix, never an empty result |
| `skills/ci-monitor` | watch Actions runs after each push on a light model (`ci-watcher`), classify, heal the feature branch |
| `skills/guide-for-beginners` | chat for people who do not code: automatic first-meeting welcome in the person's language, no commands or jargon, the agent decides the technical, asks the folder name for a new project |
| `skills/session-guide` | conversation-led sessions: briefing, goal restatement, one question at a time |
| `skills/intent-compiler` | invisible talk → brief conversion before acting |
| `skills/session-preflight` | session packet before acting |
| `skills/build-core` | short build loop (spec in five lines, thin slices, failing test first); opens the long lifecycle skills only for large or unclear work |
| `skills/triage` | many asks at once → prioritized list |
| `skills/media-investigation` | attached screenshots/videos: read all of it, report extra findings |
| `skills/systematic-debug` | four-step root cause, two-attempt stop |
| `skills/pr-quality` | honest PRs: template, self-review, local lint, CI check |
| `skills/handoff` | session state file |
| `skills/baton-pass` | continuation prompt for another tool/session when limits are near |
| `skills/caveman` | terse output |

**Quality, security & platforms (kit)**
| Skill | Role |
|---|---|
| `skills/fundamentals-audit` | race, idempotency, client trust, separation, integration tests |
| `skills/ux-check` | UX laws, states, a11y, responsiveness, UI performance |
| `skills/native-ui-qa` | native UI QA round: reference parity, root cause per item, failing test first, simulator proof, honest evidence table |
| `skills/security-core` · `identity-session` · `data-privacy` · `supply-chain` | OWASP Top 10:2025, ASVS 5.0, NIST SP 800-63-4, SSDF, SLSA |
| `skills/performance-core` · `platform-security` | Core Web Vitals, Android vitals, Apple hangs; native, web, WebView, desktop |
| `skills/ci-device-lab` | device lab in GitHub Actions: emulator, simulator, APK/TestFlight, Expo OTA/EAS, Maestro |

**Engineering lifecycle — imported from [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) (MIT)**
| Skill | Role |
|---|---|
| `spec-driven-development` · `planning-and-task-breakdown` | spec before code; small, ordered tasks |
| `incremental-implementation` · `test-driven-development` | thin verified slices; red-green-refactor |
| `code-review-and-quality` · `code-simplification` | five-axis review; clarity over cleverness |
| `git-workflow-and-versioning` · `ci-cd-and-automation` | branches, commits, conflicts; pipelines and quality gates |
| `api-and-interface-design` · `frontend-ui-engineering` · `browser-testing-with-devtools` | stable interfaces; accessible UIs; real-browser debugging |
| `observability-and-instrumentation` · `shipping-and-launch` · `deprecation-and-migration` · `documentation-and-adrs` | logs/metrics/traces; launches; removals; decisions |
| `source-driven-development` · `doubt-driven-development` | official docs over memory; adversarial review of decisions |

**Build-an-app pack — [Jakeschincariol/replica-skill](https://github.com/Jakeschincariol/replica-skill) (MIT)** · clean-room: rebuild what an app does, never its code, logo, copy or content
| Skill | Role |
|---|---|
| `skills/replica-recon` | reverse-engineer an app's screens, flows, components and data model from public pages, screenshots and your own account |
| `skills/replica-architect` · `replica-design` · `replica-build` · `replica-backend` | stack/schema/API plan; design tokens; screen-by-screen rebuild; auth, database, payments |
| `skills/replica-test` · `replica-diff` | Playwright flow tests and bug reports; parity score and visual diff against the original |
| `skills/replica-entrepreneur` · `replica-brand` · `replica-launch` · `replica-deploy` | what users hate in real reviews; own name and brand; landing page and store listing; ship on your domain |

**Binary & runtime analysis — [morluto/rea](https://github.com/morluto/rea) (MIT)**
| Skill | Role |
|---|---|
| `skills/reverse-engineer-anything` | decompile and compare shipped binaries, APKs, Electron/JS apps and firmware with the REA MCP server (`npx rea-agents setup`); authorized, lawful analysis only (`DISCLAIMER.md`); the kit's approval gate applies before any run against a target |

Both are in the `full` profile only (niche, large). Overlapping upstream skills are mapped to the kit's own (`systematic-debug`, `security-core`, `performance-core`, `session-guide`). Update with [`tools/sync_upstream_skills.py`](tools/sync_upstream_skills.py); notices in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

**Profiles** (`profiles.json`): `lite` (15 skills) for small projects · `standard` (29) for apps with real users · `full` (all 52, including the two packs above) when the project builds in CI. Fewer skills = fewer always-loaded tokens.

Also: `output-styles/caveman.md` (terse output style), `hooks/hooks.json` (plugin hooks), `agents/` (light-model sub-agents).

## Standard docs
`TRACK` · `00-MAP` · `MODES` (Fixer, Builder, Product, Architect, Lens, Auditor) · `WORKFLOW` · `QUALITY-GATES` (G1/G2) · `DONE` · `SAFEGUARDS` · `TASK-CONTRACT` · `HANDOFF-TEMPLATE` · `REWORK-LEDGER` · `OWNER-DECISIONS-TEMPLATE` · `ORCHESTRATION` · `THREAT-MODEL` · `CHANGELOG-GUIDE` · `CONTEXT-BUDGET` · `CANARY` · `CONVERSATION` · `NO-HOOKS` · `SECURITY-PERFORMANCE`

## For people who do not code
No `/commands`, no prompts. On the first message of a project the agent greets in 3 lines, in the language the person wrote, and asks one open question; it detects an empty folder (interview → asks the folder name → builds), existing work (asks once to organize it) or a project that already has the kit. From then on every message carries a one-line reminder to stay in plain words (`--audience beginner|dev|auto`, default adapts to how the person writes), so nothing depends on remembering anything. Small problems are fixed silently; results are shown, not code. Details: [`ONBOARDING.md`](skills/agent-kit/standard/ONBOARDING.md). To get the kit without typing commands, commit [`claude-settings.beginner.json`](skills/agent-kit/templates/claude-settings.beginner.json) as `.claude/settings.json` (one trust prompt on first open) or vendor it with the installer.

## More features
- **Meeting-style sessions** (see above): plain talk becomes an invisible brief; no prompt engineering needed.
- **Pass the baton:** statusline shows weekly/5-hour usage; near the limit the agent offers a self-contained continuation prompt for any IDE or model.
- **Early, lossless compaction** at 200k tokens with state re-injection.
- **Approval gate enforced** (`action-guard`): a seatbelt, not a sandbox.
- **PR quality:** template + local linter + optional CI check that fails PRs with unfilled evidence, `PASS` without proof, secrets or `pull_request_target`.
- **Measured:** `python3 .claude/agent-kit/metrics.py report` (counts only, never prompt text), rework hotspots, i18n parity.
- **Trusted hooks:** hash-checked against the install manifest; optional CI guard for `.claude/` changes.

## FAQ
**Does it work without Claude Code?** Yes. Codex, Cursor, Copilot, Gemini CLI and others read `AGENTS.md`; `NO-HOOKS.md` lists the duties to do by hand. Only the automation (hooks, sub-agents, output style) is Claude-specific.

**Will self-heal let the agent do something dangerous?** No. The envelope covers small, reversible, in-scope fixes; secrets, production, migrations, releases, the default branch and test weakening are stop conditions, and `action-guard` still asks before risky commands.

**Does the CI watcher cost a lot?** It runs on `haiku` and spends most of its time in a polling script; the main agent is not blocked.

**Can I turn a gate off?** `AGENT_KIT_CHECK_GATE=0` (runs `.claude/agent-kit/check` after edits; opt-in, off without that file), `AGENT_KIT_TRACK_GATE=0` (evidence), `AGENT_KIT_LEARN_GATE=0` (learning lines), `AGENT_KIT_MAX_LINES=0` (reply length), `AGENT_KIT_GUARD=0`, or remove a hook from `.claude/settings.json`.

## Notes
- `autoCompactWindow` / `CLAUDE_CODE_AUTO_COMPACT_WINDOW` (100k–1M). If a Claude Code version ignores them from project settings, put them in `~/.claude/settings.json`.
- Plugins cannot set `outputStyle`, `env` or `statusLine`; the installer writes those to the project settings.
- Canary: optional weak signal that the agent loaded the rules (a form of address used in every reply, never written to files).

## What it runs, stores and sends
Everything the plugin runs is readable source in this repository (bash and Python 3 standard library, no packages, no downloads at install).

- **Hooks** (`hooks/hooks.json` → `skills/agent-kit/assets/claude/`): run locally with `bash` and `python3`. They read the hook input, the project's git state (`git status`, `git log`, `git branch`) and the project's handoff file, and print short text for the agent. They never send data over the network, with one opt-in exception below. The one hook that runs project code is the Stop hook's check, and only when you write the command in `.claude/agent-kit/check` (or `AGENT_KIT_CHECK_CMD`).
- **Stored on your machine, outside the project:** `~/.local/state/agent-kit/` (or `$AGENT_KIT_STATE`) keeps counters and markers: hook rule ids and counts (never prompt or command text), compaction counts, which skills were loaded, a "welcome shown" marker and the cached latest version. `$TMPDIR/agent-kit-usage-*.json` caches plan usage when the optional status line is installed. Delete those folders to reset.
- **Network:** none by default. `update.py check` fetches one file, `skills/agent-kit/VERSION` from `raw.githubusercontent.com/lucasouzadev/agent-kit-skill`, only when you run it or set `AGENT_KIT_AUTOCHECK=1` (then at most weekly at session start). It sends nothing but the request itself.
- **Commands the agent may run when a skill asks** (not hooks, always visible in your session): `git fetch` in `repo_state.py`, the GitHub CLI `gh` (read-only) in `ci_watch.py`, and your project's own test, build and simulator commands. `action-guard.sh` asks before pushes to main, deploys, store builds, destructive SQL and secret reads.
- **No telemetry, no analytics, no credentials read or sent.**

## Brand
Banner, social images (PT/EN), launch copy and the generator live in [`docs/brand/`](docs/brand/README.md).

## Contributing
Run `bash tests/run.sh` before a PR (CI runs it too). See [CONTRIBUTING.md](CONTRIBUTING.md) and [SECURITY.md](SECURITY.md). License: [MIT](LICENSE).

<sub>Keywords: Claude Code plugin, Claude Code hooks, agent skills, AGENTS.md, CLAUDE.md template, AI coding agent workflow, Codex, Cursor rules, context engineering, self-healing agents, CI monitoring, GitHub Actions, iOS simulator, Android emulator, Expo, React Native, spec-driven development, TDD, code review, OWASP, prompt engineering.</sub>
