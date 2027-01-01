#!/usr/bin/env bash
# Exercise first launch and the public CLI without downloading weights or running inference.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
bin="$root/micro-hct"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
export HOME="$scratch/home" XDG_DATA_HOME="$scratch/data" XDG_STATE_HOME="$scratch/state"
export PATH="$scratch/bin:/usr/bin:/bin"
unset MICRO_HCT_LLAMA MICRO_HCT_OFFLINE MICRO_HCT_PERMISSION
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
grep -q 'You \[project\]' "$scratch/chat"
[[ $(wc -l <"$LOG") == 4 ]]
# A process launch error must survive a plausible success response from the model.
chmod 700 src/main.blood
ln -s "$(command -v bash)" "$scratch/bin/bash"
if PATH="$scratch/bin" EDIT_TEST=1 "$bin" run "change namespace" >"$scratch/failed"; then exit 1; fi
grep -q '"status":"check_failed"' "$scratch/failed"
grep -q 'blood check failed' "$scratch/failed"
grep -q 'namespace sample' src/main.blood
[[ $(stat -c %a src/main.blood) == 700 ]]
echo "CLI smoke tests passed."
