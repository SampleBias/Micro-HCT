---
name: blood
description: Develop, debug, or review Blood language projects. Use for .blood source, Blood manifests, packages, compiler diagnostics, tests, and builds.
---

# Blood development

Use this skill for ordinary Blood work, including changes to the compiler and standard library. For a requested UT_MODE lifecycle with independent review and acceptance, use `blood-of-ut` with this skill.

## Find the project and toolchain

- Read the applicable project instructions, `package.blood`, any enclosing `workspace.blood`, and `package.lock` when dependency resolution matters. Find the affected member, namespace, source layout, executable entry, and CI targets before choosing commands. A standalone `.blood` script can run with `blood run FILE.blood -- ARGS` using `std` without package dependencies.
- From the relevant root, run `blood --version` and use the project's pinned toolchain. Blood is pre-alpha. Prefer the installed `blood guide TOPIC`, `blood VERB -h`, and the project's matching upstream release when syntax or flags differ. Keep toolchain upgrades and migrations scoped to the user's task. For setup or migration, use the [official installation instructions](https://github.com/anomalyco/blood#get-started) and `blood guide upgrading`.
- For work in the Blood compiler repository, read its local `AGENTS.md`, `docs/compiler-workflow.md`, `docs/style.md`, and `docs/invariants.md`. Those describe the bootstrap compiler, store setup, and subsystem-specific checks.

## Write Blood code

- Before adding a reusable helper, search the codebase and use `blood pkg search TERM` for first-party packages. Inspect actual signatures with `blood map --sig 'std.*TERM*'` and `blood show --sig SYMBOL`. Use `blood show --docs SYMBOL` for contracts or `blood show --expanded SYMBOL` for derive output. Preview a dependency with `blood pkg add NAME --dry-run` and preserve the manifest and lockfile together when changing dependencies.
- Write explicit `pub` and `priv` for new declarations according to project conventions. Use `let` bindings, `.Some(value)` and `.None` in typed contexts, and brace closures such as `{ x => x.ok }`. Use `///` for caller-visible contracts the signature leaves implicit, including units, ordering, and ownership constraints.
- A plain parameter borrows, `mut` borrows exclusively, and `move` transfers ownership. Spell `mut` and `move` at explicit argument sites. Prefer a view while its owner is live, use `get_view` where absence is expected, and materialize a result with `to_owned()` or `to_vec()` when it must outlive the borrow. Consume linear resources on every structured exit. Traps skip `defer` and `errdefer`.
- Declare service dependencies with `needs` and typed failures with `fails` after the return type. Wire service layers with `provide` at the entry point or test, and keep transforms independent of host I/O. Propagate failures with `?` and handle specific errors when there is a recovery path. Use `??` when a fallback is part of the contract. Prefer fallible or optional lookups over indexing when malformed input can land outside the bounds.
- Inspect `Dep.caps`, transitive `Grant` entries, `test_caps`, and FFI permissions when changing dependencies or effects. Grant the capabilities the code needs. Treat FFI as trusted native execution and consult the upstream defaults for runtime and package trust assumptions. See the [package guide](https://github.com/anomalyco/blood/blob/HEAD/docs/guide/packages.md) and [Blood defaults](https://github.com/anomalyco/blood/blob/HEAD/docs/blood-defaults.md).

## Check the affected behavior

1. Iterate with `blood test -k 'test name' path/to/area_tests.blood` or the relevant project test command. Prefer sibling `*_tests.blood` files in multi-file packages. Use layers such as `std.sys.MemFs` and `std.sys.Clock.Fixed` to test I/O and time deterministically. For a seeded failure, preserve the emitted token and reproduce it with `blood test --replay TOKEN` using the matching engine when needed.
2. Inspect test selection and results. A filter with no match exits `2`. Testing a source file selects reaching tests and can miss unused code or the executable entry. Use `blood test --list` when selection is unclear.
3. Finish with `blood check` and `blood lint` over the affected package or workspace as required by the project. Build the relevant entry and target for changes to compiled artifacts, and exercise the normal entry point when its behavior changed. For a script without a manifest, exercise it with `blood run FILE.blood -- ARGS`. Blood 0.0.30 requires a package or store context for standalone check, lint, and test commands.

Capture the first actionable diagnostic and recheck after fixing it. Use `blood VERB -h` and `blood guide traps` for supported options and common diagnostic causes.

For deeper language and test details, see the [official Blood skill](https://github.com/anomalyco/blood/blob/HEAD/skills/blood/SKILL.md) and [Blood guide index](https://github.com/anomalyco/blood/blob/HEAD/docs/guide/README.md).
