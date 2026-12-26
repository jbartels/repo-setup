#!/usr/bin/env bash
# Link new-repo into ~/.local/bin (or $BIN_DIR).
set -euo pipefail
root="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bin="${BIN_DIR:-$HOME/.local/bin}"
target="$bin/new-repo"
if [ -e "$target" ] && [ ! -L "$target" ]; then
  echo "$target exists and is not a link; not overwriting it" >&2
  exit 1
fi
mkdir -p "$bin"
ln -sfn "$root/new-repo" "$target"
echo "Linked $target"
case ":$PATH:" in
  *":$bin:"*) ;;
  *) echo "Add $bin to your PATH to run new-repo from anywhere" ;;
esac
