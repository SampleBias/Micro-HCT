#!/usr/bin/env bash
# Opt-in test with the real GGUF. Trusted turns run Bash as the current user.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/src"
cat >"$work/package.blood" <<'EOF'
Package {
    name: "sample"
    version: "0.1.0"
    src: "src"
    entry: "sample.main"
}
EOF
printf 'namespace sample\n\npub fn main() -> u8 { 73u8 }\n' >"$work/src/main.blood"
export MICRO_HCT_OFFLINE=1 MICRO_HCT_PERMISSION=workspace XDG_STATE_HOME="$work/state"
"$root/micro-hct" run --workspace "$work" --prompt \
  'In this Blood project change src/main.blood so main returns 42u8 instead of 73u8. Read it, edit it, then run blood check and report.' | tee "$work/report"
grep -qF '42u8' "$work/src/main.blood"
grep -qF 'blood check passed' "$work/report"
(cd "$work" && blood check)
echo "Live Blood edit passed."

# Navigate locally, switch Blood workspaces and clear the conversation while
# there is a live model. Bash must use the final directory and the worker must
# report ready just once.
unset MICRO_HCT_PERMISSION
export XDG_STATE_HOME="$work/chat-state"
printf '%s\n' 'hello' '!' 'cd src' 'ls' 'exit' \
  'Use Bash to run pwd and report the current path.' '/cd ..' '/clear' \
  'Can you build the project?' 'Thanks!' 'exit' |
  "$root/micro-hct" agent --workspace "$work" >"$work/chat" 2>&1
log=("$XDG_STATE_HOME"/micro-hct/sessions/*.jsonl)
if [[ $(grep -c 'Qwen 3.5 ready' "$work/chat") != 1 ]] ||
   ! awk '
     /"role":"user"/ { turn++ }
     /"role":"assistant"/ { answers++ }
     /"role":"call"/ && (turn == 1 || turn == 4) { wrong++ }
     /"role":"call"/ && /execute_bash_command/ && turn == 2 { shell++ }
     /"role":"tool"/ && /blood build passed/ && turn == 3 { built++ }
     END { exit !(answers == 4 && !wrong && shell && built) }
   ' "${log[0]}" || ! grep -Fq "bash passed (exit 0)\\n$work/src" "${log[0]}"; then
  cat "$work/chat" >&2
  exit 1
fi
code=0
"$work/sample" || code=$?
[[ $code == 42 ]]
echo "Live conversation, Bash and build passed."

# The alternating letters and digits exceed a 4096-token window. Keep the
# answer at both ends so the test also checks the attachment survives clipping.
mkdir "$work/notes"
awk 'BEGIN {
  print "The release codename is Plumtree."
  for (i=0; i<2940; i++) printf "a1"
  print "\nThe release codename is Plumtree."
}' >"$work/notes/notes.md"
export XDG_STATE_HOME="$work/compact-state"
printf '%s\n' '/add notes.md' 'What is the release codename in the attached notes? Answer only with its name.' 'hello' 'exit' |
  MICRO_HCT_CTX=4096 "$root/micro-hct" agent --permission read-only --workspace "$work/notes" >"$work/compact" 2>&1
log=("$XDG_STATE_HOME"/micro-hct/sessions/*.jsonl)
grep -q '"role":"compact"' "${log[0]}"
grep -qi '"role":"assistant".*Plumtree' "${log[0]}"
[[ $(grep -c '"role":"assistant"' "${log[0]}") == 2 ]]
[[ $(grep -c 'Qwen 3.5 ready' "$work/compact") == 1 ]]
echo "Live compaction and follow-up passed."

# Test the behavior independently of the model's own assertions and answer.
mkdir "$work/new"
"$root/micro-hct" run --workspace "$work/new" \
  'Create a new Blood project named signalbox here that prints "Signal ready" instead of the default greeting. Update the test, run blood test, then build it.' | tee "$work/new-report"
for command in 'blood new . --name signalbox' 'blood test' 'blood build'; do
  grep -qF "\"command\":\"$command\",\"status\":\"passed\"" "$work/new-report"
done
[[ -f "$work/new/package.blood" && -x "$work/new/signalbox" ]]
(cd "$work/new" && blood check && blood test && ./signalbox >"$work/output")
printf 'Signal ready\n' | cmp - "$work/output"
echo "Live project creation, test, build and exact executable output passed."

# A shell script is also a complete task without a Blood manifest.
mkdir "$work/scripts"
"$root/micro-hct" run --workspace "$work/scripts" \
  'Create a Bash script named greet.sh in this folder that prints "hello agent". Use Bash to run it and check the output.' | tee "$work/script-report"
grep -qF '"tool":"execute_bash_command"' "$work/script-report"
grep -qF '"output":"hello agent' "$work/script-report"
[[ ! -e "$work/scripts/package.blood" ]]
(cd "$work/scripts" && bash -n greet.sh && bash greet.sh >"$work/script-output")
printf 'hello agent\n' | cmp - "$work/script-output"
echo "Live Bash script creation and execution passed."
