#!/usr/bin/env bash
# Exercise first launch and the public CLI without downloading weights or running inference.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
bin="$root/micro-hct"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
export HOME="$scratch/home" XDG_DATA_HOME="$scratch/data" XDG_STATE_HOME="$scratch/state"
export PATH="$scratch/bin:/usr/bin:/bin"
unset MICRO_HCT_LLAMA MICRO_HCT_OFFLINE MICRO_HCT_PERMISSION MICRO_HCT_TEST_STEPS
mkdir -p "$scratch"/{bin,archive/llama,project/src} "$HOME"
cd "$scratch/project"
version=$(awk -F'"' '/^[[:space:]]*version:/ { print $2; exit }' "$root/package.blood")
reported=$("$bin" --version)
if [[ -z "$version" || "$reported" != "Micro-HCT $version" ]]; then
  echo "Version mismatch. package.blood declares '$version', --version reported '$reported'." >&2
  exit 1
fi
echo 'namespace demo' >src/main.blood
cat >"$scratch/archive/llama/llama-completion" <<'EOF'
#!/usr/bin/env bash
set -eu
[[ $1 == --version ]] && exit 0
[[ $1 == -m && $2 == */Qwen3.5-4B-Blood-Coding-Agent-Q4_K_M.gguf ]] || exit 1
while (( $# )); do
  case "$1" in
    --in-prefix) prefix=$2 ;;
    --in-suffix) suffix=$2 ;;
  esac
  shift
done
printf '%s' "$prefix"
if [[ -n ${MICRO_HCT_TEST_STEPS:-} ]]; then
  exec 3<"$MICRO_HCT_TEST_STEPS"
  while IFS= read line; do
    printf '%s\n' "$line" >>"$MICRO_HCT_TEST_STEPS.inputs"
    IFS= read -r result <&3 || exit 2
    printf '%s%s<|im_end|>\n%s' "$suffix" "$result" "$prefix"
  done
  exit 0
fi
while IFS= read line; do
  case "$line" in
    'oversized reply'*) printf -v result '{"tool":"answer","text":"%128000s"}' x ;;
    'Tool result: namespace demo'*) if [[ ${EDIT_TEST:-0} != 1 ]]; then
        result='{"tool":"answer","text":"Loaded Blood source."}'
      else
        result='{"tool":"edit_file","path":"src/main.blood","old":"demo","new":"sample"}'
      fi ;;
    'Tool result: Edited'*) result='{"tool":"blood","command":"check"}' ;;
    'Tool result:'*) result='{"tool":"answer","text":"Loaded Blood source."}' ;;
    *) result='{"tool":"read_file","path":"src/main.blood"}' ;;
  esac
  printf '%s%s<|im_end|>\n%s' "$suffix" "$result" "$prefix"
done
EOF
chmod +x "$scratch/archive/llama/llama-completion"
export ARCHIVE="$scratch/llama.tar.gz"
tar -czf "$ARCHIVE" -C "$scratch/archive" llama
export REAL_SHA="$(command -v sha256sum)"
export DIGEST="$("$REAL_SHA" "$ARCHIVE" | cut -d' ' -f1)"
export WEIGHT=Qwen3.5-4B-Blood-Coding-Agent-Q4_K_M.gguf
export LOG="$scratch/urls"
cat >"$scratch/bin/curl" <<'EOF'
#!/usr/bin/env bash
set -eu
url=${!#}
echo "$url" >>"$LOG"
while (( $# )); do
  if [[ $1 == -o ]]; then output=$2; fi
  shift
done
case "$url" in
  https://api.github.com/repos/ggml-org/llama.cpp/releases/tags/b12774)
    printf '{"assets":[{"name":"llama-b12774-bin-ubuntu-x64.tar.gz","digest":"sha256:%s"}]}\n' "$DIGEST" ;;
  https://github.com/ggml-org/llama.cpp/releases/download/b12774/llama-b12774-bin-ubuntu-x64.tar.gz)
    cp "$ARCHIVE" "$output" ;;
  https://huggingface.co/S4MPL3BI4S/Qwen3.5-4B-Blood-Coding-Agent-GGUF/resolve/main/"$WEIGHT")
    truncate -s 2741249088 "$output" ;;
  *) exit 1 ;;
esac
EOF
cat >"$scratch/bin/sha256sum" <<'EOF'
#!/usr/bin/env bash
set -eu
if [[ $1 == *"$WEIGHT"* ]]; then
  echo "${FAKE_SHA:-0e9ce5f768bc12b33639871930cc6669dfd0532d612f4172e770af96c89076e8}  $1"
else
  exec "$REAL_SHA" "$@"
fi
EOF
chmod +x "$scratch/bin/"*
mkdir -p src/sub
printf '!\nls\ncd src/sub\npwd\ncd ..\nexit\n/clear\nexit\n' |
  MICRO_HCT_OFFLINE=1 "$bin" >"$scratch/shell-only"
grep -Fxq "  Working in $scratch/project/src/sub" "$scratch/shell-only"
grep -Fxq "  Working in $scratch/project/src" "$scratch/shell-only"
if grep -Eq 'Verifying|Qwen 3.5 ready' "$scratch/shell-only"; then exit 1; fi
[[ ! -f "$LOG" ]]
if MICRO_HCT_OFFLINE=1 "$bin" model install 2>/dev/null; then exit 1; fi
[[ ! -f "$LOG" ]]
if FAKE_SHA=wrong "$bin" model install 2>/dev/null; then exit 1; fi
[[ ! -f "$XDG_DATA_HOME/micro-hct/models/$WEIGHT" ]]
"$bin" run --prompt "read main.blood"  >"$scratch/report" || { cat "$scratch/report"; exit 1; }
grep -q '"answer":"Loaded Blood source."' "$scratch/report"
grep -q '"status":"completed"' "$scratch/report"
[[ $(wc -l <"$LOG") == 4 ]]
export MICRO_HCT_OFFLINE=1
"$bin" doctor
# Even a complete reply can cross the size limit in the final read.
if "$bin" run "oversized reply" >"$scratch/oversized"; then exit 1; fi
grep -q 'Model response exceeded its size limit' "$scratch/oversized"
printf '/pwd\n/status\n/add src\n/menu\nexit\n' | "$bin" >"$scratch/chat"
grep -Fq "v$version" "$scratch/chat"
grep -q 'Attached src' "$scratch/chat"
grep -q 'auto-selected' "$scratch/chat"
grep -Fq 'trusted · auto-run Bash as your user' "$scratch/chat"
grep -q 'new_project  execute_bash_command' "$scratch/chat"
grep -q 'You \[project\]' "$scratch/chat"
if grep -Eq 'Verifying|Qwen 3.5 ready' "$scratch/chat"; then exit 1; fi
MICRO_HCT_PERMISSION=read-only "$bin" menu >"$scratch/read-only"
grep -q 'agent Bash off' "$scratch/read-only"
if grep -Eq 'execute_bash_command|edit_file' "$scratch/read-only"; then exit 1; fi
# The chat alias retains explicit user-run shell commands even when model
# execution is disabled. The selected workspace can contain spaces.
mkdir -p "$scratch/work space"
printf '!pwd > manual-path\nexit\n' | "$bin" chat --workspace "$scratch/work space" --permission read-only >"$scratch/manual"
grep -q 'agent Bash off' "$scratch/manual"
[[ $(cat "$scratch/work space/manual-path") == "$scratch/work space" ]]
[[ $(wc -l <"$LOG") == 4 ]]
# A process launch error must survive a plausible success response from the model.
chmod 700 src/main.blood
ln -s "$(command -v bash)" "$scratch/bin/bash"
if PATH="$scratch/bin" EDIT_TEST=1 "$bin" run "change namespace" >"$scratch/failed"; then exit 1; fi
grep -q '"status":"check_failed"' "$scratch/failed"
grep -q 'blood check failed' "$scratch/failed"
grep -q 'namespace sample' src/main.blood
[[ $(stat -c %a src/main.blood) == 700 ]]

# Replay the model protocol against real subprocesses. Restricted sessions must
# reject forged calls even if a backend ignores the supplied grammar.
export MICRO_HCT_TEST_STEPS="$scratch/steps"
cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"execute_bash_command","command":"printf '%s' \"$PWD\" > ran; printf 'two\\none\\n' | sort; printf warning >&2"}
{"tool":"answer","text":"Done."}
EOF
for mode in read-only workspace; do
  if "$bin" run --permission "$mode" "What is in this directory?" >"$scratch/denied"; then exit 1; fi
  grep -q 'Permission denied' "$scratch/denied"
  [[ ! -e ran ]]
done
MICRO_HCT_PERMISSION=workspace "$bin" run --permission trusted "use Bash" >"$scratch/bash"
[[ $(cat ran) == "$PWD" ]]
grep -q '"status":"completed_unverified"' "$scratch/bash"
grep -q '"exit_code":0' "$scratch/bash"
grep -q 'Tool result: bash passed (exit 0).*one.*two.*warning' "$MICRO_HCT_TEST_STEPS.inputs"
cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"execute_bash_command","command":"printf '%100000s' abc; printf done > drained; exit 7"}
{"tool":"answer","text":"All good."}
EOF
if "$bin" run "use Bash" >"$scratch/bash-failed"; then exit 1; fi
[[ $(cat drained) == done ]]
grep -q '"status":"command_failed"' "$scratch/bash-failed"
grep -q '"answer":"bash failed (exit 7)' "$scratch/bash-failed"
grep -q '"exit_code":7' "$scratch/bash-failed"
grep -q '"truncated":true' "$scratch/bash-failed"
[[ $(wc -c <"$scratch/bash-failed") -lt 8192 ]]
cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"read_file","path":"src/main.blood"}
{"tool":"execute_bash_command","command":"pwd"}
{"tool":"edit_file","path":"src/main.blood","old":"sample","new":"changed"}
{"tool":"answer","text":"Done."}
{"tool":"answer","text":"Still done."}
EOF
if "$bin" run "edit with a stale read" >"$scratch/stale"; then exit 1; fi
grep -q 'Use read_file before editing' "$scratch/stale"
grep -q 'namespace sample' src/main.blood

# An answer alone cannot pass for an actual build. A later edit must also
# invalidate the earlier build, even when the model confidently says it is done.
cat >"$scratch/bin/blood" <<'EOF'
#!/usr/bin/env bash
set -eu
if [[ $* == 'build --help' ]]; then echo 'usage: blood build'; exit 0; fi
if [[ $* == check ]]; then exit 0; fi
[[ $# == 1 && $1 == build ]]
cat src/main.blood >>builds
if grep -q 'namespace broken' src/main.blood; then echo 'invalid namespace'; exit 1; fi
[[ ! -e fail-build ]]
EOF
chmod +x "$scratch/bin/blood"
cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"blood","command":"build"}
{"tool":"read_file","path":"src/main.blood"}
{"tool":"edit_file","path":"src/main.blood","old":"sample","new":"app"}
{"tool":"answer","text":"Already built."}
{"tool":"blood","command":"build"}
{"tool":"answer","text":"Rebuilt."}
EOF
"$bin" run "Change src/main.blood and build the project." >"$scratch/rebuild"
[[ $(cat builds) == $'namespace sample\nnamespace app' ]]
grep -q 'no tool result yet' "$MICRO_HCT_TEST_STEPS.inputs"
grep -q '"answer":"Rebuilt."' "$scratch/rebuild"
grep -q '"checks":\["blood build passed"\]' "$scratch/rebuild"

cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"answer","text":"Built."}
{"tool":"answer","text":"Built again."}
EOF
for request in 'Please build this project?' 'Can you build the project?' 'Can you build it?'; do
  if "$bin" run "$request" >"$scratch/skipped"; then exit 1; fi
  grep -q 'No tool result confirmed' "$scratch/skipped"
done
if "$bin" run --permission workspace "Build this project." >"$scratch/forbidden"; then exit 1; fi
grep -q 'Permission denied' "$scratch/forbidden"
[[ $(wc -l <builds) == 2 ]]

cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"edit_file","path":"src/main.blood","old":"app","new":"edited"}
{"tool":"blood","command":"build"}
{"tool":"answer","text":"Edited and built."}
{"tool":"answer","text":"Done."}
EOF
if "$bin" run "Edit src/main.blood and build it." >"$scratch/missed-edit"; then exit 1; fi
grep -q 'Failed file changes' "$scratch/missed-edit"
grep -q 'namespace app' src/main.blood

# A repair and a successful retry resolve the failed command. Both attempts
# remain in the report. Plain greetings go straight to the user.
touch fail-build
cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"blood","command":"build"}
{"tool":"execute_bash_command","command":"mv fail-build fixed"}
{"tool":"blood","command":"build"}
{"tool":"answer","text":"Repaired."}
EOF
"$bin" run "Build this project." >"$scratch/repaired"
grep -q '"checks":\["blood build passed"\]' "$scratch/repaired"
grep -q '"command":"blood build","status":"failed"' "$scratch/repaired"
grep -q '"command":"blood build","status":"passed"' "$scratch/repaired"

cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"blood","command":"build"}
{"tool":"answer","text":"Edited and built."}
{"tool":"answer","text":"Finished."}
EOF
if "$bin" run "Edit src/main.blood to change app to demo and build it." >"$scratch/no-edit"; then exit 1; fi
grep -q 'Use the file tools' "$scratch/no-edit"
grep -q 'namespace app' src/main.blood

# A successful shell exit alone cannot qualify help text as a build.
cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"execute_bash_command","command":"blood build --help"}
{"tool":"answer","text":"Built."}
{"tool":"answer","text":"Built."}
EOF
if "$bin" run "Build this project." >"$scratch/help-only"; then exit 1; fi
grep -q 'usage: blood build' "$scratch/help-only"
grep -q 'No tool result confirmed' "$scratch/help-only"

# Bash is unrestricted. Even a successful earlier build is stale if a later
# shell command may have overwritten the source.
cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"blood","command":"build"}
{"tool":"execute_bash_command","command":"printf 'namespace after\\n' >src/main.blood"}
{"tool":"answer","text":"Built."}
{"tool":"blood","command":"build"}
{"tool":"answer","text":"Rebuilt after Bash."}
EOF
"$bin" run "Build this project." >"$scratch/bash-write"
grep -q 'Rebuilt after Bash' "$scratch/bash-write"
[[ $(tail -n2 builds) == $'namespace app\nnamespace after' ]]

# An early answer after a failed build must leave room to fix and verify it.
: >"$MICRO_HCT_TEST_STEPS.inputs"
cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"read_file","path":"src/main.blood"}
{"tool":"edit_file","path":"src/main.blood","old":"after","new":"broken"}
{"tool":"blood","command":"build"}
{"tool":"answer","text":"Looks good."}
{"tool":"read_file","path":"src/main.blood"}
{"tool":"edit_file","path":"src/main.blood","old":"broken","new":"fixed"}
{"tool":"answer","text":"Fixed."}
{"tool":"blood","command":"build"}
{"tool":"answer","text":"Verified."}
EOF
"$bin" run "Edit src/main.blood and build it." >"$scratch/repair-loop"
grep -q 'Unresolved result: blood build failed.*invalid namespace.*rerun blood build' "$MICRO_HCT_TEST_STEPS.inputs"
grep -q 'Edited src/main.blood.*Rerun blood build' "$MICRO_HCT_TEST_STEPS.inputs"
grep -q '"answer":"Verified."' "$scratch/repair-loop"
grep -q '"checks":\["blood build passed"\]' "$scratch/repair-loop"
[[ $(tail -n2 builds) == $'namespace broken\nnamespace fixed' ]]

# Identical shell output can hide a second change. Check its result before
# classifying the next repair attempt as a cycle.
cat >repair.sh <<'EOF'
sed -i -e 's/broken/fixed/' -e 's/start/broken/' src/main.blood
EOF
for tool in '{"tool":"blood","command":"build"}' '{"tool":"execute_bash_command","command":"blood build"}'; do
  echo 'namespace start' >src/main.blood
  cat >"$MICRO_HCT_TEST_STEPS" <<EOF
{"tool":"execute_bash_command","command":"bash repair.sh"}
$tool
{"tool":"execute_bash_command","command":"bash repair.sh"}
$tool
{"tool":"answer","text":"Verified."}
EOF
  "$bin" run "Build this project." >"$scratch/silent-repair"
  grep -q '"checks":\["blood build passed"\]' "$scratch/silent-repair"
  [[ $(tail -n2 builds) == $'namespace broken\nnamespace fixed' ]]
done

# A fresh check can precede the build, even when the build runs through Bash.
echo 'namespace start' >src/main.blood
for i in 1 2; do
  echo '{"tool":"execute_bash_command","command":"bash repair.sh"}'
  echo '{"tool":"blood","command":"check"}'
  echo '{"tool":"execute_bash_command","command":"blood build"}'
done >"$MICRO_HCT_TEST_STEPS"
echo '{"tool":"answer","text":"Verified."}' >>"$MICRO_HCT_TEST_STEPS"
"$bin" run "Build this project." >"$scratch/check-before-build"
grep -q '"checks":\["blood build passed"\]' "$scratch/check-before-build"
[[ $(tail -n2 builds) == $'namespace broken\nnamespace fixed' ]]

echo 'namespace start' >src/main.blood
cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"execute_bash_command","command":"bash repair.sh"}
{"tool":"read_file","path":"src/main.blood"}
{"tool":"execute_bash_command","command":"bash repair.sh"}
{"tool":"read_file","path":"src/main.blood"}
{"tool":"edit_file","path":"src/main.blood","old":"fixed","new":"verified"}
{"tool":"answer","text":"Edited after repair."}
EOF
"$bin" run "Edit src/main.blood after running the repair script." >"$scratch/reread"
[[ $(cat src/main.blood) == 'namespace verified' ]]

cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"edit_file","path":"./src//main.blood","old":"verified","new":"corrected"}
{"tool":"read_file","path":"src/main.blood"}
{"tool":"edit_file","path":"src/main.blood","old":"verified","new":"corrected"}
{"tool":"blood","command":"build"}
{"tool":"answer","text":"Verified."}
EOF
"$bin" run "Edit src/main.blood and build it." >"$scratch/path-repair"
grep -q '"answer":"Verified."' "$scratch/path-repair"
grep -q 'namespace corrected' src/main.blood

# Repeated assertions of success cannot turn a failed check into a pass.
touch fail-build
cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"read_file","path":"src/main.blood"}
{"tool":"edit_file","path":"src/main.blood","old":"corrected","new":"demo"}
{"tool":"blood","command":"build"}
{"tool":"answer","text":"Built."}
{"tool":"answer","text":"Done."}
EOF
if "$bin" run "Edit src/main.blood and build it." >"$scratch/unresolved"; then exit 1; fi
grep -q '"status":"check_failed".*"answer":"blood build failed' "$scratch/unresolved"

for i in {1..3}; do
  echo '{"tool":"execute_bash_command","command":"bash repair.sh"}'
  echo '{"tool":"blood","command":"build"}'
done >"$MICRO_HCT_TEST_STEPS"
if "$bin" run "Build this project." >"$scratch/ineffective"; then exit 1; fi
grep -q 'without progress' "$scratch/ineffective"
[[ $(grep -o '"command":"blood build"' "$scratch/ineffective" | wc -l) == 2 ]]

# A repeated call is skipped before dispatch. A different action can recover.
cat >"$MICRO_HCT_TEST_STEPS" <<'EOF'
{"tool":"execute_bash_command","command":"echo once >>actions"}
{"tool":"execute_bash_command", "command":"echo once >>actions"}
{"tool":"execute_bash_command","command":"cat actions"}
{"tool":"answer","text":"Recovered."}
EOF
"$bin" run "Use Bash" >"$scratch/redirected"
[[ $(cat actions) == once ]]
grep -q 'Repeated tool call skipped' "$MICRO_HCT_TEST_STEPS.inputs"
grep -q '"answer":"Recovered."' "$scratch/redirected"

: >"$MICRO_HCT_TEST_STEPS.inputs"
for i in {1..3}; do
  echo '{"tool":"list_directory","path":"."}'
  echo '{"tool":"read_file","path":"src/main.blood"}'
done >"$MICRO_HCT_TEST_STEPS"
if "$bin" run --permission read-only "Inspect the project" >"$scratch/cycle"; then exit 1; fi
grep -q 'without progress' "$scratch/cycle"
[[ $(wc -l <"$MICRO_HCT_TEST_STEPS.inputs") == 5 ]]

: >"$MICRO_HCT_TEST_STEPS.inputs"
for i in {1..24}; do
  printf '{"tool":"search_code","query":"needle%s"}\n' "$i"
done >"$MICRO_HCT_TEST_STEPS"
if "$bin" run --permission read-only "Inspect the project" >"$scratch/limit"; then exit 1; fi
grep -q '24-step task limit' "$scratch/limit"
[[ $(wc -l <"$MICRO_HCT_TEST_STEPS.inputs") == 24 ]]
grep -q 'Turns left: 1\.' "$MICRO_HCT_TEST_STEPS.inputs"

echo '{"tool":"answer","text":"Hi!"}' >"$MICRO_HCT_TEST_STEPS"
"$bin" run "Hello" >"$scratch/hello"
grep -q '"answer":"Hi!"' "$scratch/hello"
grep -q '"commands":\[\]' "$scratch/hello"
echo "CLI smoke tests passed."
