# Verification and review

## Select the gates

Use the pinned toolchain and the actual project or CI command from the correct root. Run required gates for the affected configuration, including other targets or members when the changed contract reaches them.

| Gate | Evidence to collect |
| --- | --- |
| Check | `blood check` over the affected package or workspace. Cover changed code even when tests do not reach it. |
| Lint | `blood lint` with the project's configuration. Preserve the required lint baseline and inspect warning and advice output. |
| Test | `blood test` or the configured suite. Capture selection, skips, refusals, and failures. Use focused tests for iteration and the required suite for acceptance. |
| Build | `blood build` for the configured entry or `blood build ENTRY -o OUT` with the required target, profile, and artifact type. Use a scratch output path when possible. |
| Behavioral check | Exercise the shipped CLI, script, or other affected public entry point when needed. Record the input, output or observable result, and exit status. |

- **Workspace or package.** Check the affected members and their callers. Use the entry and profile that CI or users build. A pure library with no required artifact can mark build inapplicable and state why. A required library artifact or consumer fixture still needs its configured build.
- **Standalone script.** Use `blood run FILE.blood -- ARGS` with representative inputs to verify the script as shipped. Blood 0.0.28 requires a package or store context for `check`, `lint`, and `test`, even with a file path. If those gates are required, use the project's harness or a scratch package with the exact source, and record its manifest and any limits. If it ships as a binary, verify the actual package or entry used to build it.
- **Compiler checkout.** Follow local `AGENTS.md`, seed-toolchain requirements, and `docs/compiler-workflow.md`. Check and lint changed areas, run reaching tests, and rebuild the compiler and replay a reduced example when changing its emitted behavior or diagnostics. Include checkout-required CI checks. [Official compiler workflow](https://github.com/anomalyco/blood/blob/HEAD/docs/compiler-workflow.md)

## Keep the evidence tied to the candidate

- Record the baseline and candidate identity, including the relevant staged, unstaged, and untracked contents, manifests, lockfile, and test assets. Use a read-only diff plus explicit untracked contents or a verified copy. Preserve the user's staging area. A commit SHA alone identifies only committed content.
- For each check record the working directory, command and relevant flags or environment, observed exit status, and enough output to support its result. Distinguish an observed `FAIL` from `BLOCKED` (such as a missing toolchain, dependency, permission, or applicable test that could not be selected). A skipped downstream check has no result. An empty `blood test` selection provides no positive test evidence even if another test command passed. Record `N/A` with the reason for any genuinely inapplicable gate.
- Inspect dependencies, test execution, FFI, and build steps before running candidate code. Use the host's permitted isolation with separate writable output and, if needed, a separate `BLOOD_CACHE_DIR` outside the checkout or `--db DIR`. Use `--frozen` for locked offline resolution where appropriate and supported. `--read-only-store` governs Blood store synchronization and may refuse source drift. Use host isolation to protect sources, secrets, and network access.
- Verify the identity again after checks and review. A change to the candidate, toolchain, dependency lock, or other relevant input invalidates the affected evidence. A cache hit counts only when it applies to this candidate and configuration. Use a fresh store or documented bypass when provenance is unclear.

## Independent review

Send the reviewer these inputs in a fresh context, using the host's permitted review mechanism.

- The user's task, acceptance criteria, candidate identity, relevant files and diff including new files, and the toolchain and target.
- The applicable project instructions, Blood language guidance, and the commands or raw evidence needed to reproduce the checks. Omit the implementer's private context and claimed verdict.
- The review assignment. Inspect correctness, edge cases, ownership and resource cleanup, capability and error handling, API contracts, maintainability, test coverage, and scope. Keep candidate sources read-only and run permitted checks in isolation when appropriate. Report `PASS`, `FAIL`, or `BLOCKED`, with file and line for findings, commands and observed results for checks performed, and any coverage limitation.

Record the reviewer's identity and separation from implementation. A review on stale or modified source cannot satisfy the gate. If verification is blocked, keep the finding and name the exact dependency needed to continue. A host that can only provide a self-review can still gather check evidence and repair defects while independent acceptance remains blocked.
