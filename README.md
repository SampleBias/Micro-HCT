# Micro-HCT

**a microhematocrit local code agent harness for Blood**

Micro-HCT is a terminal coding agent written in [Blood](https://github.com/anomalyco/blood). Ask it to inspect a repository, change files, run Bash commands, create a Blood project, or build and test a fix. It shows each tool call and uses the result to decide what to do next. You can also ask short questions in the same session.

It runs one local model, the [Qwen 3.5 4B Blood Coding Agent](https://huggingface.co/S4MPL3BI4S/Qwen3.5-4B-Blood-Coding-Agent-GGUF).

> **Trusted mode is the default.** The model can run Bash automatically as your user, with your environment and access to files outside the project. Use it only with trusted code and input. Choose `--permission workspace` to disable model-run Bash, project creation, tests and builds, or `--permission read-only` for inspection.

## Version history

| Micro-HCT | Date | Blood | Changes |
| --- | --- | --- | --- |
| [v0.2.0](https://github.com/SampleBias/Micro-HCT/tree/v0.2.0) | 2027-01-01 | 0.0.30 | Added automatic Bash, script editing, Blood project creation, build verification and command history. Trusted mode is now the default. Use `--permission` to restrict tools. |
| [v0.1.1](https://github.com/SampleBias/Micro-HCT/tree/v0.1.1) | 2027-01-01 | 0.0.30 | Pinned the compiler and `ansi` to the same Blood release. Updated terminal sizing and keyboard input for the new `std.os.Libc` requirement. |
| [0.1.0](https://github.com/SampleBias/Micro-HCT/tree/f48589c9d6d89c7c5e6d51bae421cbbb550e0845) | 2026-12-31 | 0.0.28 | Initial Blood port with local Qwen chat, file tools and one-shot runs. [Original menu](assets/micro-hct-menu.png) |

Run `./start-micro-hct.sh --version` to check your Micro-HCT version. Starting with v0.1.1, [Git tags](https://github.com/SampleBias/Micro-HCT/tags) follow `vMAJOR.MINOR.PATCH`. Features increment the minor number. Fixes and Blood compatibility updates increment the patch number.

## Start

Micro-HCT pins [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) in `package.blood`. If you already have Blood, run `blood toolchain install 0.0.30` to install this version alongside your default.

The build needs LLD and Clang 16+ on x86-64. On Linux and macOS ARM64, use Clang 18+ or Apple Clang 17+. The launcher and automatic runtime installer also use Bash, curl, tar, and sha256sum or shasum. Automatic runtime installation targets Linux and macOS on x86-64 and ARM64. The Linux x86-64 build has been exercised locally.

```bash
./start-micro-hct.sh --workspace /path/to/blood-project
```

The launcher builds the Blood binary when needed. Without `--workspace`, it opens the current folder. The default command is `agent`. The old `chat` command opens the same session. Type a coding request to load Qwen. Shell commands and the menu are available immediately.

```text
You [hello]> Use Bash to show the current directory and git status.
You [hello]> Read src/main.blood, fix the failing test and run blood test.
You [hello]> Build this Blood project.
You [hello]> What changed?
You [hello]> exit
```

To start a project in an empty directory, try a one-shot run from this checkout.

```bash
work="$(mktemp -d)"
./start-micro-hct.sh run --workspace "$work" "Create a new Blood project named demo here and build it."
"$work/demo"
```

### How the model loads

1. Micro-HCT looks for `llama-completion` on PATH, in its own data directory, or in the existing Syndicoder runtime cache. Otherwise it installs the [llama.cpp b12774](https://github.com/ggml-org/llama.cpp/releases/tag/b12774) archive after checking its GitHub release digest. The Linux automatic install uses the CPU build. Set `MICRO_HCT_LLAMA` to an accelerator-enabled executable for GPU support.
2. It checks its own model cache and the exact LM Studio path under `~/.lmstudio/models/S4MPL3BI4S/Qwen3.5-4B-Blood-Coding-Agent-GGUF/`. If missing, it fetches only `Qwen3.5-4B-Blood-Coding-Agent-Q4_K_M.gguf` from that Hugging Face repository. Interrupted model transfers resume. The vision projector is unnecessary for code.
3. It verifies the 2,741,249,088-byte file against SHA-256 `0e9ce5f768bc12b33639871930cc6669dfd0532d612f4172e770af96c89076e8`, pinned from the local Q4_K_M file. A mismatch stops startup.
4. On the first coding request, the Blood client starts an offline worker with the matching llama.cpp shared library from the pinned release. The worker keeps Qwen loaded while the client clears conversation state on workspace changes and `/clear`. The worker uses pipes and needs no account, API key, or server. Standalone or differently versioned `llama-completion` overrides still work and restart on the first coding request after a context reset.

`./micro-hct runtime install` and `./micro-hct model install` prepare the two dependencies separately. `./micro-hct doctor` checks the runtime and verifies the cached model. `./micro-hct status` prints paths without downloading.

### Long sessions

The pinned worker counts the incoming tokens before inference and reserves up to 1,536 tokens for a reply. When space runs low, it clears the conversation cache while keeping Qwen loaded. Micro-HCT continues with the full request, tool progress, current checks and the latest result. It keeps recent conversation when space allows. Large attachments and tool results may become marked excerpts. The session journal records each compaction under `compact`.

If an action runs out of room mid-reply, Micro-HCT discards the partial action and asks once for a shorter one. Completed edits and commands stay recorded. For a single request that exceeds even a fresh window, put the long text in a file and ask the agent to read it in sections.

## Session menu

| Input | Action |
| --- | --- |
| `/menu`, `/help`, `1` | Display the selected model and commands |
| `/pwd`, `/cd path`, `!cd path` | Inspect or switch the workspace. Switching starts a clean context |
| `/add path` | Attach a Blood file, Markdown file, or Blood source tree to the next request |
| `/check`, `/lint`, `/test`, `/build` | Run the Blood command yourself and include its output with the next request |
| `/skills`, `/skills blood`, `/skills blood-of-ut` | List the bundled guides or attach one to the next request |
| `/status`, `/model`, `/clear` | Inspect the session or reset conversation and read history |
| `!cmd`, `!` | Run your own Bash command or enter a shell prompt. Type `exit` to leave shell mode |
| Tab, ↑, ↓ | Complete paths or recall previous input in an interactive styled terminal |
| Ctrl+I or Ctrl+C | Interrupt generation or an agent command. Enter guidance to retry with a fresh model context. Existing writes remain |
| `exit`, `quit`, Ctrl+D | End the session |

## Agent tools and permissions

The agent calls one tool at a time and can take up to 24 model turns per task. After each result, the harness updates a short plan with the turns left, changed files, current checks and remaining work. For example, on `Edit main.blood and build it`, a failed build prompts a repair. After the edit, the next step becomes a fresh build. A request to run a check and report its result can finish with the observed failure.

If the model answers early, the harness gives it one reminder for the current unfinished step. New work can earn another reminder. If the same diagnostic persists, the model can change approach or report the blocker. The harness skips a repeated call or cycle and asks for a different approach, then stops if repetition continues without progress. You can inspect these decisions in the session journal's `feedback` entries.

The harness recognizes common requests for edits and commands and can miss less direct phrasing. It never runs prose from a reply as a command.

Pass `--permission` to an interactive or one-shot run to override `MICRO_HCT_PERMISSION`.

| Mode | File tools | Blood commands | Agent Bash |
| --- | --- | --- | --- |
| `trusted` (default) | Read and write Blood, `package.lock`, Markdown and `.sh` | new, check, lint, test, build | Automatic |
| `workspace` | Read Blood, `package.lock` and Markdown. Write Blood and `package.lock` | check, lint | Off |
| `read-only` | Read Blood, `package.lock` and Markdown | None | Off |

- `list_directory`, `search_code`, `read_file`, `create_file` and `edit_file` use relative paths. They reject parent traversal, hidden entries and symlinks. An edit requires a recent read, an unchanged file and a unique match. Reads return about 6 KB at a time with `start_line` continuation. The file limit is 512,000 bytes.
- `new_project` runs `blood new . --name NAME` in the active directory. The template has `main.blood` and `package.blood` at the root. The `blood` tool runs one of `check`, `lint`, `test` or `build` with a three-minute limit.
- `execute_bash_command` runs a fresh `bash -c` in the active directory with standard input from `/dev/null` and a 60-second limit. Use `/cd` for a persistent directory change. Commands return the exit status and up to 4,000 bytes of combined standard output and error.

Bash clears cached reads and prior check results because it can change files. File edits also invalidate prior checks. A requested build needs a fresh `blood` tool result or the exact `blood build` command in Bash. All attempts remain in the command history.

The file restrictions apply to the built-in file tools. **Bash is unsandboxed.** Blood commands inherit your environment, can resolve dependencies and may run project code. Commands you type directly, including `!` and `/build`, run as your user in every mode. Review edits and verify results before relying on them.

## One task and resume

```bash
./micro-hct run --workspace ~/hello --permission workspace --prompt "Inspect src/main.blood and fix the compiler error."
./micro-hct run --workspace ~/hello --resume /path/to/session.jsonl "Continue with the tests."
```

A run prints JSON with `status`, `answer`, `changes`, `checks`, `commands` and the `session` journal path. The command history includes the command, status, exit code, output and a truncation flag. A successful retry resolves the previous failure and both attempts stay in the history.

`completed_unverified` means a file changed or Bash ran. `changes` covers built-in file edits and generated project files. Arbitrary Bash side effects are outside that list. An unresolved Blood check (`check_failed`), shell or project creation failure (`command_failed`), or agent error (`error`) returns a nonzero exit.

Provide one argument or pipe the task on stdin. Resume restores recent user and assistant messages for the same workspace. It requires fresh reads before editing.

Local journals can contain code, prompts and tool output. They are created with mode 0600 under `$XDG_STATE_HOME/micro-hct/sessions` (default `~/.local/state/micro-hct/sessions`). Model downloads and the runtime live under `$XDG_DATA_HOME/micro-hct` (default `~/.local/share/micro-hct`).

| Setting | Default |
| --- | --- |
| `MICRO_HCT_PERMISSION` | `trusted`. Set `workspace` or `read-only` to restrict agent tools |
| `MICRO_HCT_CTX` | Defaults to `8192` tokens. The pinned worker reports token usage after each reply. Standalone completion binaries use their own context handling and an estimated count |
| `MICRO_HCT_GPU_LAYERS` | `auto`. Set `0` to force CPU |
| `MICRO_HCT_OFFLINE` | Set `1` to prevent runtime and GGUF downloads |
| `MICRO_HCT_PIN_HEADER` | Set `false` for normal terminal scrollback |
| `NO_COLOR` | Set to `1` for plain text |

## Build and verification

```bash
blood check
blood lint
blood test
blood build --opt 1 -o micro-hct
./tests/smoke.sh
./tests/live.sh
```

The launcher uses optimization level 1 to avoid the Blood compiler warning about Clang 23.1.5 at higher levels. The Linux x86-64 smoke test uses local stand-ins for downloads and inference. The optional live test uses the cached model and runtime. It edits a temporary package, switches between brief replies and tools, builds and runs a new Blood project, and creates and runs a Bash script. It exercises trusted mode, including real Bash.

[Blood Skillz](https://github.com/SampleBias/Blood-Skillz-) is bundled under `skills/` with project instructions in `AGENTS.md`. To register both skills in a writable Codex home, run `./scripts/install-skills.sh` and start a new Codex session. Existing different skills are preserved.

For a project-local Codex home, use the following in the Micro-HCT directory. This selects a separate Codex configuration for that session.

```bash
CODEX_HOME="$PWD/.codex-local" ./scripts/install-skills.sh
CODEX_HOME="$PWD/.codex-local" codex
```

## Credits

Ported from [Syndicoder](https://github.com/SampleBias/Syndicoder/tree/89e88d1d307584aa89d6618e5f2b6be31c901a11). Terminal components and tests are adapted from [Blood Bath](https://github.com/SampleBias/BloodBath/tree/17749da09df87f2fb4115f3ca40327d62e5ab5ea). See [LICENSE](LICENSE) and the [skills license](skills/LICENSE). The GGUF is distributed separately under Apache-2.0.
