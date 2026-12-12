#!/usr/bin/env bash
# dots rustup [-n]: install rustup with the official installer.
# --no-modify-path: the installer must not write to the symlinked shell files.
# home/.zshenv loads ~/.cargo/env.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dots_parse_flags "$@"
dots_no_args "dots rustup"

if command -v rustup >/dev/null 2>&1 || [ -x "$HOME/.cargo/bin/rustup" ]; then
  dots_log rustup "already installed"
  exit 0
fi

dots_run bash -c "curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path"
