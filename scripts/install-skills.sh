#!/usr/bin/env bash
# Offline installation from the verified project copies.
set -euo pipefail
cd "$(dirname "$0")/.."
dest="${CODEX_HOME:-$HOME/.codex}/skills"
mkdir -p "$dest"
for name in blood blood-of-ut; do
  if [[ -e "$dest/$name" || -L "$dest/$name" ]]; then
    diff -qr "skills/$name" "$dest/$name" || { echo "Keeping different existing skill $dest/$name" >&2; exit 1; }
  else
    cp -R "skills/$name" "$dest/"
  fi
  echo "Installed $dest/$name"
done
