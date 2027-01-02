#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bin="$root/micro-hct"
# Keep the caller's working directory as the Blood workspace.
if [[ ! -x "$bin" ]] || [[ -n "$(find "$root/src" "$root/native" "$root/package.blood" "$root/package.lock" -type f -newer "$bin" -print -quit)" ]]; then
  command -v blood >/dev/null || { echo "Install Blood 0.0.30 first. See README.md." >&2; exit 1; }
  (cd "$root" && blood build --opt 1 -o "$bin") >&2
fi
exec "$bin" "$@"
