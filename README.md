# Micro-HCT

**a microhematocrit local code agent harness for Blood**

![Micro-HCT’s red terminal menu with the Qwen 3.5 4B Blood Coding Agent selected](assets/micro-hct-menu.png)

Micro-HCT is a terminal coding agent written in [Blood](https://github.com/anomalyco/blood). It has a menu, project navigation, file tools and one-shot runs. Its single model is the [Qwen 3.5 4B Blood Coding Agent](https://huggingface.co/S4MPL3BI4S/Qwen3.5-4B-Blood-Coding-Agent-GGUF). The red header, prompt, and Markdown rendering follow the Big Blood Brother, Blood Bath.

## Version history

| Micro-HCT | Date | Blood | Changes |
| --- | --- | --- | --- |
| [v0.1.1](https://github.com/SampleBias/Micro-HCT/tree/v0.1.1) | 2027-01-01 | 0.0.30 | Pinned the compiler and `ansi` to the same Blood release. Updated terminal sizing and keyboard input for the new `std.os.Libc` requirement. |
| [0.1.0](https://github.com/SampleBias/Micro-HCT/tree/f48589c9d6d89c7c5e6d51bae421cbbb550e0845) | 2026-12-31 | 0.0.28 | Initial Blood port with local Qwen chat, file tools and one-shot runs. |

Run `./start-micro-hct.sh --version` to check your Micro-HCT version. Starting with v0.1.1, [Git tags](https://github.com/SampleBias/Micro-HCT/tags) follow `vMAJOR.MINOR.PATCH`. Fixes and Blood compatibility updates increment the patch number.

## Start

Micro-HCT pins [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) in `package.blood`. If you already have Blood, run `blood toolchain install 0.0.30` to install this version alongside your default.

The build needs LLD and Clang 16+ on x86-64. On Linux and macOS ARM64, use Clang 18+ or Apple Clang 17+. The launcher and automatic runtime installer also use Bash, curl, tar, and sha256sum or shasum. Automatic runtime installation targets Linux and macOS on x86-64 and ARM64. The Linux x86-64 build has been exercised locally.

```bash
./start-micro-hct.sh --workspace /path/to/blood-project
```

The launcher builds the Blood binary when needed. Without `--workspace`, it opens the current folder. Run `./micro-hct menu` to preview the menu without loading anything. On launch the single numbered entry is already selected. Wait for **Qwen 3.5 ready** and type a task.

```text
You [hello]> Read src/main.blood, explain the return type and run blood check.
You [hello]> /add src
You [hello]> Add a regression test for the parser.
You [hello]> /test
You [hello]> exit
```

### How the model loads

1. Micro-HCT looks for `llama-completion` on PATH, in its own data directory, or in the existing Syndicoder runtime cache. Otherwise it installs the [llama.cpp b12774](https://github.com/ggml-org/llama.cpp/releases/tag/b12774) archive after checking its GitHub release digest. The Linux automatic install uses the CPU build. Set `MICRO_HCT_LLAMA` to an accelerator-enabled executable for GPU support.
2. It checks its own model cache and the exact LM Studio path under `~/.lmstudio/models/S4MPL3BI4S/Qwen3.5-4B-Blood-Coding-Agent-GGUF/`. If missing, it fetches only `Qwen3.5-4B-Blood-Coding-Agent-Q4_K_M.gguf` from that Hugging Face repository. Interrupted model transfers resume. The vision projector is unnecessary for code.
3. It verifies the 2,741,249,088-byte file against SHA-256 `0e9ce5f768bc12b33639871930cc6669dfd0532d612f4172e770af96c89076e8`, pinned from the local Q4_K_M file. A mismatch stops startup.
4. The Blood client starts a persistent offline llama.cpp process and exchanges ChatML over pipes. No account, API key, HTTP server, or model picker is required. Startup may take some time on CPU.

`./micro-hct runtime install` and `./micro-hct model install` prepare the two dependencies separately. `./micro-hct doctor` checks the runtime and verifies the cached model. `./micro-hct status` prints paths without downloading.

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
| Ctrl+I or Ctrl+C | Interrupt generation. Enter guidance to retry with a fresh model context. Existing writes remain |
| `exit`, `quit`, Ctrl+D | End the session |

The model calls one tool at a time. It can list directories, search Blood source, read files, create new files and replace exact text. A change requires a prior read, an unchanged file and a unique match. File tools reject absolute paths, parent traversal, hidden entries and symlinks. Writes are limited to `.blood` and `package.lock`. Reads also allow Markdown. Read results are bounded to about 6 KB with `start_line` continuation. Files over 512,000 bytes are skipped or refused. A task allows 16 model replies.

The model has no shell tool. `MICRO_HCT_PERMISSION` sets its access.

| Mode | File tools | Blood commands |
| --- | --- | --- |
| `read-only` | Read | None |
| `workspace` (default) | Read and write in the current workspace | check, lint |
| `trusted` | Same file scope | check, lint, test, build |

These are application-level controls. Toolchain commands inherit your environment, can resolve dependencies and may run project code. Use trusted projects for tests and builds. Commands you type directly, including `!`, run as your user in every mode. Review generated edits before relying on them.

## One task and resume

```bash
./micro-hct run --workspace ~/hello --prompt "Inspect src/main.blood and fix the compiler error."
./micro-hct run --workspace ~/hello --resume /path/to/session.jsonl "Continue with the tests."
```

A run prints JSON with the answer, changed files, checks and journal path. `completed_unverified` means files changed and still need review, even if a listed check passed. A failed check on the current revision or an agent error returns a nonzero exit. Provide one argument or pipe the task on stdin. Resume restores recent user and assistant messages for the same workspace. It requires fresh reads before editing.

Local journals can contain code, prompts and tool output. They are created with mode 0600 under `$XDG_STATE_HOME/micro-hct/sessions` (default `~/.local/state/micro-hct/sessions`). Model downloads and the runtime live under `$XDG_DATA_HOME/micro-hct` (default `~/.local/share/micro-hct`).

| Setting | Default |
| --- | --- |
| `MICRO_HCT_CTX` | `8192` tokens. Prompt usage is an estimate |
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

The launcher uses optimization level 1 to avoid the Blood compiler warning about Clang 23.1.5 at higher levels. The Linux x86-64 smoke test uses local stand-ins for downloads and inference. The optional live test needs the cached model and runtime. It checks an edit in a temporary Blood package and reruns the compiler.

[Blood Skillz](https://github.com/SampleBias/Blood-Skillz-) is bundled under `skills/` with project instructions in `AGENTS.md`. To register both skills in a writable Codex home, run `./scripts/install-skills.sh` and start a new Codex session. Existing different skills are preserved.

For a project-local Codex home, use the following in the Micro-HCT directory. This selects a separate Codex configuration for that session.

```bash
CODEX_HOME="$PWD/.codex-local" ./scripts/install-skills.sh
CODEX_HOME="$PWD/.codex-local" codex
```

## Credits

Ported from [Syndicoder](https://github.com/SampleBias/Syndicoder/tree/89e88d1d307584aa89d6618e5f2b6be31c901a11). Terminal components and tests are adapted from [Blood Bath](https://github.com/SampleBias/BloodBath/tree/17749da09df87f2fb4115f3ca40327d62e5ab5ea). See [LICENSE](LICENSE) and the [skills license](skills/LICENSE). The GGUF is distributed separately under Apache-2.0.
