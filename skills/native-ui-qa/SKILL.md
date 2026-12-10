---
name: native-ui-qa
description: QA round for native mobile UI (iOS/Android) - compare the app against a reference video or screenshots, find the root cause of each QA item, fix in ordered batches with failing tests first, prove it on a simulator or device and report honest evidence. Use on a QA list, a reference recording, "it does not look like the reference", tab bars, sheets, drawers, composers, transitions, or before saying a native UI change is Done.
---

# Native UI QA

Why: native UI bugs hide in motion, states and platform details that unit tests and a green Maestro run do not see, and each blind fix-and-rebuild costs a build cycle. This skill is the QA layer; it leans on other kit skills instead of repeating them:
media `media-investigation` · triage `triage` · UX laws, states, a11y `ux-check` · builds and Maestro `e2e-flow` · simulator in CI `ci-device-lab` · failures `self-heal` · gates `QUALITY-GATES.md`.

## Non-negotiables
- No native build (TestFlight, signed APK, store) without the owner's order **per execution**; simulator builds only with the owner's authorization (`ci-device-lab`).
- Investigation is read-only until the owner approves it. One root cause per PR; never mix a fix with an improvement.
- A passing Maestro run is not visual proof: every screenshot is opened and read.
- Merge, staging, OTA/build, device test and production are different steps; never report one as another.
- Every evidence row is PASS, FAIL, BLOCKED, NOT RUN or N/A, with the reason. No proof = NOT RUN, never a guess.

## Flow
1. **Read the input.** Reference video/screens → `media-investigation` (extract frames, compare point by point: size, colour, state, motion, timing). List what the reference does and the app does not, including what the owner did not mention. QA list → number the items, keep the owner's order, `triage` for priority. Missing repro info → one question at a time.
2. **Investigate (QUALITY-G1).** Per item, in this format:
   `Symptom / Steps / Expected / Actual / Cause (file:line) / Fix / Proof (capture or test)`.
   No cause found → "cause not found", never an invented one. Also define: named captures, the state matrix (below), and delivery: OTA (JS only), build (native), server, or build + OTA. Save to the project's QA folder with the date and **stop for approval** of open decisions.
3. **Fix in batches.** Crash and data loss → behaviour → polish. Write the failing test first and confirm it fails without the fix: a test that passes on broken code proves nothing. After the fix, check the neighbours: fixing the drawer must not break the sheet, the composer or the tab bar.
4. **Prove it on screen (QUALITY-G2).** iOS simulator runs on a hosted Mac (`ci-device-lab`), not on Linux. If the owner asks only to "open and check the screens", skip Maestro: build, open, capture, read. Physical-only checks go to a "device pending" list.
5. **Report**, ≤ 15 lines: delivery, evidence table (state + reason + SHA or run id), device-pending list, next action. Each change ends with Cause / Choice / Concept.

## State matrix (extends `ux-check`)
- **Platform:** iOS vs Android parity; phone/tablet; rotation and screen cut-outs if supported; safe areas.
- **Touch targets:** ≥ 44 pt on iOS, ≥ 48 dp on Android.
- **Screen readers:** VoiceOver and TalkBack reach every item, including menus opened by long press.
- **Text and motion:** 1.3x and 2x text with no clipping; reduced motion keeps the function with a fade.
- **Gestures:** the system back gesture never fights a draggable bar, drawer or sheet.
- **Keyboard:** the active field is never covered, also with a sheet open.
- **Theme:** light and dark.
- **Data:** empty, one item, many items, very long text, offline, error and loading.
- **Haptics:** only where the platform or the reference uses them.

## Hot spots to read frame by frame
- **Tab bar:** selected icon filled and animated; selection background with colour, motion and morph while dragging between items; transitions show the target's placeholder, never stale content; the bar's gradient keeps content from passing under the items.
- **Long-press menu:** compact size, rounded selection.
- **Composer:** compact size; open and close motion.
- **Sheets and drawers:** opening a sheet does not close the drawer behind it.
- **Launch:** the splash lives outside the UI framework's mount node; "first paint" counts only visible, readable, opaque content.
- **Init order:** a value read before it exists (temporal dead zone) crashes on the first tap; cover it with a test.

## Captures and performance
- Name captures `screen-state-theme-scale.png` (e.g. `tabbar-selected-dark-2x.png`) so a reviewer finds them without opening each one.
- Measure before and after, on a device: cold start, frame pacing of the key animation, memory. No measurement → NOT RUN.

Sources: Apple Human Interface Guidelines (Accessibility, hit targets); Android Developers, Accessibility (touch target size).
