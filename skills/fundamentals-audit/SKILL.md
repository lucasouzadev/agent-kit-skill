---
name: fundamentals-audit
description: Read-only audit of five engineering fundamentals - integration tests, never trust the client, race conditions, idempotency, separation of concerns. Use before touching money, quotas, invites, limited slots, webhooks, authorization rules or migrations, when the same bug keeps returning, or to audit an app built with AI.
---

# Fundamentals audit (read-only)

Do not edit files, run migrations, install anything or touch production. Only read code and run read-only commands. Deliver a report file in the project's QA folder (`<date>-fundamentals-audit.md`). Project anchors (paths, test harness) live in the project docs listed in `AGENTS.md` §4.

Order: 1 integration → 2 client trust → 3 race → 4 idempotency → 5 separation. **Write the findings of each stage before starting the next.** Why: findings written at the end get mixed up or lost, and an early stage often changes how to read a later one.

1. **Integration.**
   - Is a test tool configured, and is the test database separate from production? Give the command that runs everything. Run it only if it cannot touch production, and report passed/failed counts.
   - List the critical flows (sign-up, login, checkout, subscription, webhooks) and classify each: **real route** (the test hits the real endpoint and database) / **mock only** / **none**. Mock only is a finding.
   - A test failing on a real bug goes to the bug list; never skip, delete or loosen it.
2. **Client trust.**
   - Price, discount, permission, admin role or plan limit enforced only in the client: the server must recompute it.
   - Keys and tokens in client code or in browser-exposed env vars (`NEXT_PUBLIC_`, `VITE_`, `EXPO_PUBLIC_` or equivalent): classify each as **public by design** (e.g. a publishable/anon key) or **secret** (a leak, rotate it).
   - Database exposed through an API (e.g. Supabase): tables with row-level security off; permissive policies (`USING (true)`, `WITH CHECK (true)`, rules that never compare to the caller's identity, e.g. `auth.uid()`). **Explain each policy in one plain sentence in the owner's language** ("anyone logged in can edit any row"). Test: user A cannot read or write user B's data.
3. **Race.** Every read-decide-write on a limited resource (stock, coupon, balance, credit, slot, invite). Read the whole function first: an early lock may already serialize it.
   - For each: what happens when **two identical requests arrive together**, and is there a unique constraint, atomic conditional update or row lock protecting it?
   - Protection that relies on an in-memory lock, a Redis lock with expiry or a cached read is a finding: it fails across instances or on expiry. Say whether the database alone would solve it.
   - Prove with a concurrency test before listing it. Fix order: unique constraint → atomic conditional update (check rows affected) → row/advisory lock.
4. **Idempotency.**
   - Webhooks: signature verified on the **raw** body; processed events stored with a unique event ID; order-independent. Say what happens when the same event arrives twice.
   - Payment-provider calls carry an idempotency key.
   - Test: send the same event twice.
5. **Separation.** The longest files and what each mixes (UI, business rules, database or external service access). Name candidate #1 to refactor, and write characterization tests **before** refactoring.

## Report
- **Top 5 findings by risk**, highest first, at the top.
- One table per stage: finding · risk (high/medium/low) · file:line · simplest fix · the test that proves it.
- Cannot verify → "not verified" + reason. Never guess.
- End with **which fix to run first and why** (usually the one that loses money or data, or leaks another user's data, with the smallest change). Each fix becomes its own task and PR (one root cause per PR).
