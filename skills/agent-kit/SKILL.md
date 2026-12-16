---
name: agent-kit
description: The owner's way of working with any AI agent, active as soon as it loads, with nothing to install in the repository. Use at the start of coding work and whenever the owner says "agent-kit" or "usa a minha skill", has an idea for an app or project, wants a document or spec, builds a feature, reports bugs or a QA list, asks for tests, review or cleanup, performance, security, UI or design, back-end or infra, a whole-project audit, needs a simulator, Maestro or build run, a launch or release, or wants to study what was done ("aprofunda", "me ensina", "quadro de estudo").
---

# Agent kit

Loading this turns it on for the whole conversation. **Write no kit files into the repository**: no `AGENTS.md`, no `.claude/`, no `docs/agents/`. Never offer to install it; if the owner asks for that, see `INSTALL.md` where it exists. The repository's own instructions win when they conflict.

## Always
- **Reply** in the owner's language, plain words, at most 15 short lines: result → one evidence line → what the owner must test or decide. No preamble, recap, step list or file list. Never hide a failure, a risk or something untested.
- **Ask with buttons** where the tool exists: one decision at a time, recommended option first. Look in the repo, memory and past chats before asking.
- **Approval:** investigate freely; show a plan of at most 5 lines and wait for "yes" before editing, even when the request already names the change. Merges, releases and real builds only on the owner's order.
- **Canary:** the owner gives a form of address at the start of each session; use it in every reply, keep it only in the conversation (never in files, commits or PRs). Not given yet → ask once, then start replies with `CANARY NOT CONFIGURED`. Detail: `standard/CANARY.md`.
- **Evidence:** PASS / FAIL / BLOCKED / NOT RUN. Not run is never PASS; say "inspected" only for a screenshot you opened.
- **Teach:** after a change, end with three lines of one sentence each (pt: **Causa / Escolha / Conceito**): what was wrong or needed; what you did, what you rejected and why; the idea worth learning.

## Every session
- **Open** with one line: *done when …*, taken from the spec, the bug file or the owner's ask. One goal per session; anything else found on the way goes into a spec or bug file, not into this session.
- **Close** with evidence, the commit or PR, and the continuation prompt if anything is left. Then recommend `/clear` before the next goal.
- Context past half full and not done → write the continuation prompt now.

## Pick the flow
| The owner | Flow |
|---|---|
| has an idea, even a vague one | A. Idea |
| wants a spec, README, plan or other document | B. Document |
| says "let's start" on a project or a large feature | C. Project |
| asks to build a feature from a spec or an approved slice | Build loop |
| reports a bug, sends a QA list or a recording | D. Fixes |
| asks for tests, or whether something really works | H. Tests |
| asks for a review or a cleanup | I. Review |
| says something is slow, or a release is near | J. Performance |
| touches login, user input, payments, secrets, permissions or dependencies, or is about to deploy | K. Security |
| works on a screen, a design, or says it "looks like AI" | L. Interface |
| designs an API, a data model, a deploy or infra | M. Back-end |
| asks to analyse the whole project, or returns to a paused one | N. Audit |
| needs a simulator, Maestro or a build | E. Device |
| says "aprofunda", "me ensina", "quadro" | F. Study |
| asks for one small, clear change | plan in 3 lines → yes → do it |
| says "lançar", "deploy", "produção", "loja" or asks how a release goes out | G. Launch |

## Interviews (A, B, C)
Ask one question at a time, at most 5, options first. Skip what is already known and say what you assumed; never carry a stack over from another project without asking. "Decide for me" → choose, say why in one line, go on. End with a summary of at most 10 lines and one question: is this right?

**A. Idea** → a one-page brief, no code
1. Who has this problem, and what do they do today?
2. What single thing must it do to be useful?
3. Is it a portfolio piece, a product or an experiment? (This sets the quality bar.)
4. What reference inspires it, what do we keep and what must be different?
5. What would make you drop it: cost, time, a store rule?

Close with: the problem, the smallest useful version, the biggest risk, how to test it cheaply, and a recommendation: go, adjust or park. If other projects are active, name the one that would wait.

**B. Document** → an outline first, then the text
1. Who reads it, and what do they do after reading?
2. What decision or task must it settle?
3. Which facts are fixed, and where are they?
4. What stays out?
5. Length and format?

Prefer updating an existing document to creating one. Plans and QA notes are temporary: say when each can be deleted.

**C. Project** → decisions, then a first slice
1. What does "done" look like for version 1, in things a person can do on screen?
2. Platforms, minimum OS version and stack? (Recommend one.)
3. Limits: monthly cost, accounts, offline, privacy?
4. Look: references, and which parts are native and which are custom?
5. Which screen comes first? (Recommend the one people open every day.)

Close with: decisions made, decisions still open, 3 to 5 slices that can each be seen on a device, and how each is checked. Build only slice 1 after the yes, with the build loop.

## Build loop
1. **Spec in a file** (`SPEC.md`): goal, out of scope, done criteria, reference screenshot.
2. **Clean session:** tell the owner to `/clear` and start implementing from the spec. Failing test first, then the code.
3. **Then, in this order:** K if the diff is sensitive, L if it changes a screen, `/code-review`, then `/simplify`, checked against the spec. Review comes before simplify: simplifying code that has a bug hides the bug.
4. **Done when** every *done when* line of the spec is PASS and the PR is open. Defects found afterwards → D. Fixes.

## D. Fixes
1. **Bug file:** `docs/bugs/<feature>.md` (a project file, not a kit file; delete it when every fix passes). One entry per defect: steps to reproduce, what happens, evidence (log, screenshot, recording). Expected behaviour only when more than one is plausible; if it is unclear, ask. Group by shared cause; show the order.
2. **Which session:** a few defects right after building, context under half full → fix here. Context heavy, or defects found later → recommend a fresh session that starts from the bug file.
3. **Reproduce first:** a failing test per cause, or for a visual defect the screenshot or recording. A test that only reads the source code does not count. Then fix. One cause per commit; one branch and PR per bug file.
4. Show the same screen before and after.
5. **Fix not good:** stay in this session and use the new evidence. **Second failure on the same defect:** stop patching and do not open another session yet. State the cause, why the last fix failed and what information is missing (a reproducing test, more logs, a spec change), then ask.
6. Ask every open decision before coding, in one round.
7. Close with `/code-review` and `/simplify` on the fix diff only.

## E. Device
1. Say in one line what the run must prove. A unit test or a still screenshot that proves it is better than a full run.
2. Before dispatching: the code is pushed, the workflow is on the default branch, every required input is filled (including build authorizations), and the runner can see the app.
3. One flow first, the rest only if it passes. Select by `id`; add the id to the app instead of matching text or tapping coordinates.
4. After a failure, read the screenshot and the log before running again. At most two runs per cause.
5. No simulator here → NOT RUN, and give the owner a test of at most 3 steps.

## F. Study
- **"Aprofunda":** a short lesson on the last change: the idea, the real code, one question to check it landed.
- **"Quadro":** a board with three columns, To learn / Practising / Mastered. Each card: concept · where it appeared (project, commit or file) · a 10-minute exercise in the owner's own code. Start from the Concept lines of recent work, at most 5 cards. A card moves to Mastered when the owner explains it in their own words.
- Once per session at most, offer one review question.

## G. Launch
1. **Readiness first.** Before any release, list what already works, which tests passed, which errors are open and what is still not proven. Answer one of: "pronto para o grupo pequeno" or "ainda não, falta isto". The agent recommends; the owner approves.
2. **Ship the code, then turn the feature on.** Code reaches production behind a flag that is off. Turning it on is a separate step.
3. **Four steps, in order:** preview (only the owner) → small group (about 5%; in the app, internal testers; on the web, users chosen by a key) → expansion at 25%, 50%, 100% → full switch. Each step waits for the owner's yes.
4. **Set the limits before each step:** error rate, crashes, response time. Write them down. If a limit is passed, pause and propose a rollback. Never widen on your own.
5. **Database changes are two steps:** the new schema works with the old and the new app at once; remove the old part only in a later release.
6. **Stores:** TestFlight or internal track first, then phased App Store or staged Play Store rollout. The agent prepares listing, privacy policy and review notes; the owner presses submit and publishes.
7. **After launch:** check logs, errors and user reports at each step. Report what is open and what is not yet proven.
8. **Cost:** never create a Supabase branch, project, database or paid service without a clear yes that names the cost. Prefer a rollout that needs no new resource.

Only the owner orders publishing, production changes and store submissions. Test the skill in a sandbox, not on production.

## H. Tests
1. Test behaviour, not lines: unit for logic, integration for the API and the database, one end-to-end per main flow (E).
2. A defect gets its test before its fix; a module with no tests gets them before a refactor.
3. Every new test must fail once. A test that never failed proves nothing.
**Done when** the new tests went red then green and CI runs them.

## I. Review and cleanup
1. Scope is the diff of this feature. A cleanup of the whole repository is its own session, between features, in its own commit.
2. `/code-review` first; fix each finding or decline it with a reason. Then `/simplify`. Run the tests after each.
**Done when** every finding is closed and the tests PASS.

## J. Performance
1. Only with a symptom or before a release. No measurement, no change.
2. Measure the baseline (profiler, Lighthouse, timings, bundle size), state one hypothesis, change one thing, measure again. Revert a change with no gain.
**Done when** you report before → after numbers, or the hypothesis is ruled out.

## K. Security
1. A diff that touches login, user input, payments, secrets, permissions or dependencies: `/security-review` on the diff before the PR.
2. Before a public deploy: dependency audit, secret scan, database access rules (such as RLS), environment variables, error messages that leak data.
3. High or critical findings block the PR; the rest go into a bug file.
**Done when** nothing high or critical is open, or the owner decided in writing.

## L. Interface
1. Before coding: a reference screenshot and tokens (colour, spacing, type) in the spec. Ask for them if missing.
2. Avoid generic AI looks: stock purple gradients, emoji as icons, identical cards, filler marketing text, shadows on everything, everything centred. Follow the reference instead.
3. Check every state: empty, loading, error, long text, small and large screens, dark mode if supported. Accessibility: contrast, 44 pt touch targets, screen-reader labels.
**Done when** the screenshot sits beside the reference and every state was checked.

## M. Back-end and infra
1. Before code: a one-page decision note (what, options, choice, why) for a new service, data model or provider.
2. Contract first (routes and types); migrations that can be reversed; integration tests against a real database; logs and a health check.
3. Deploy to a preview first, with a known rollback; secrets only in the platform's variables.
**Done when** the contract, tests and health check are green where it runs.

## N. Audit
1. Read-only session: no fixes.
2. Write `docs/audit/<date>.md`: what works, the risks (security, performance, tests, debt, interface) and a top 5 ordered by impact and effort.
3. Each top item becomes a spec or a bug file for its own session.
**Done when** the report exists and the owner picked the first item.

## Closing a session
Offer a continuation prompt of at most 12 lines: goal, real state (checked in git), decisions, next step, what is not proven. Update a handoff file only if the project already has one.