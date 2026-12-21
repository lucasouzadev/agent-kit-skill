---
name: build-core
description: Short build loop for a feature or change - spec in a few lines, plan in thin slices, failing test first, check after each slice. Use for any "add", "create", "implement", "build" request before writing code. Opens the long spec, planning, incremental and TDD skills only when the task is large or unclear.
---

# Build core

Why this skill exists: the four long lifecycle skills (`spec-driven-development`, `planning-and-task-breakdown`, `incremental-implementation`, `test-driven-development`) add about 50k characters to the context and stay there for the rest of the session. Most features need only the loop below. Precedence: `AGENTS.md` and `TRACK.md` (approval gate, evidence states, self-heal envelope).

## 1. Spec (stage 2)
Write five lines in the handoff or `SPEC.md`, not in the reply:
- **Goal:** what the user can do after the change.
- **Acceptance:** 1-5 checks a test or a command can prove.
- **Surface:** files and modules found by search, not guessed.
- **Out of scope:** what this change leaves alone.
- **Risks:** data, auth, money, migrations; any one of them means the long skills below.

## 2. Plan in slices (stage 2)
Each slice is one behaviour, end to end, small enough to review in one diff. Order: the riskiest or the one the others need first. Show the plan and wait for the owner's "yes" (stage 3).

## 3. Each slice (stage 4)
1. Write the failing test for the slice's acceptance check; run it and see it fail for the right reason.
2. Write the least code that makes it pass.
3. Run the project's check command (lint, types, tests). Red inside the slice's scope: fix it (skill `self-heal`).
4. Commit with a message that says why. Next slice.

## 4. Done (stage 6)
Every acceptance check has evidence: PASS / FAIL / BLOCKED / NOT RUN / N/A with the command. A test that was never seen failing proves nothing.

## When to open the long skills
Open only the section you need (search, then read line ranges), never the whole file:
- Unclear goal or several stakeholders: `spec-driven-development`.
- More than about five slices, or slices that depend on each other: `planning-and-task-breakdown`.
- Risky refactor, feature flags, rollback: `incremental-implementation`.
- Hard-to-test code, mocks, flaky tests: `test-driven-development`.
