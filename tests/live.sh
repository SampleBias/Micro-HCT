#!/usr/bin/env bash
# Opt-in test using the real GGUF, with all downloads disabled.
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
