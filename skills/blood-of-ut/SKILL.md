---
name: blood-of-ut
description: Run a coordinated Blood development lifecycle with Blood quality gates, independent review, repair, and acceptance. Use when the user asks for Blood of UT or UT_MODE on Blood.
---

# Blood of UT

Carry a Blood change from requirements to implementation, review, repair, and human handoff. Use `blood` for language and toolchain guidance. Read the copy from the host skill catalog or [the sibling skill](../blood/SKILL.md) in a library checkout. If this library's companion is unavailable, use the [official Blood skill](https://github.com/anomalyco/blood/blob/HEAD/skills/blood/SKILL.md) with the project's versioned guides.

## Work loop

1. **Frame the change.** Read project instructions and the package or workspace layout. Record the requested behavior, acceptance criteria, toolchain and target, and applicable checks. Capture the starting state including existing tracked edits and relevant untracked files. Identify which behavior must be exercised through an entry point or other public boundary.
2. **Implement and review comments.** Apply `blood` to the smallest cohesive change. Add or adjust focused tests where behavior needs coverage. Review the diff for changed ownership, effects, failure paths and caller contracts. Keep required docs and short explanations of constraints, invariants, and workarounds. Remove narration and correct stale comments introduced by the change.
3. **Run Blood gates.** Identify the exact candidate and use the project's `blood check`, `blood lint`, `blood test`, and `blood build` commands where applicable. Add a runtime check when the criteria require one. Record what ran, what the output proves, and any gap. Use [verification.md](references/verification.md) for package, workspace, library, script, and compiler cases.
4. **Get an independent review.** Give a fresh reviewer who did not implement the candidate its requirements, exact files and diff, and the verification scope. Keep the assignment read-only for candidate sources. Have the reviewer inspect and independently assess the evidence and return a verdict with concrete findings. Follow the host's delegation rules. When independence is unavailable, record the independent gate as `BLOCKED` and label any review in the implementation session as self-review. See the [review handoff](references/verification.md#independent-review).
5. **Decide and repair.** Apply the acceptance rules below to the unchanged candidate. For a failure, fix its cause and rerun affected checks and review on the repaired candidate. For a block, resolve authorized prerequisites and retry once something relevant changes. Keep working on in-scope tasks that can proceed independently. Stop when there is no authorized action that can make progress or the agreed budget is exhausted, and report the remaining dependency.

## Acceptance and handoff

- **`REJECT`** when a mandatory check fails or review confirms an unresolved acceptance defect. Retain any blocked checks alongside the failure.
- **`BLOCKED`** when a mandatory check lacks evidence, independent review is missing or inconclusive, or the reviewed candidate no longer matches the evidence. Record why a gate is inapplicable separately from why an applicable gate could not run.
- **`ACCEPT`** when every applicable mandatory gate passes, the independent reviewer reports `PASS`, and the evidence covers all acceptance criteria for this candidate.

At acceptance, report `READY_FOR_HUMAN_TESTING` with a reproducible procedure and expected results. Reserve `COMPLETE` for recorded human testing and explicit final sign-off for that candidate, following any requested hold or checkpoint. Report the changes, candidate identity, gate commands and results, reviewer verdict, and any open finding or remaining dependency. Keep verification evidence outside the candidate when its presence would change the snapshot.
