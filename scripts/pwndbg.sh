#!/usr/bin/env bash
# dots pwndbg [-n]: install pwndbg. Optional.
# Method from https://github.com/pwndbg/pwndbg (README, "Installation"):
# - macOS: Homebrew tap, LLDB variant (only LLDB can debug Mach-O binaries).
# - Linux: the portable installer, GDB variant.
# It does not write to any file in home/.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dots_parse_flags "$@"

if command -v pwndbg >/dev/null 2>&1 || command -v pwndbg-lldb >/dev/null 2>&1; then
  dots_log pwndbg "already installed"
  exit 0
fi

case "$(dots_os)" in
  darwin) dots_run brew install pwndbg/tap/pwndbg-lldb ;;
  *) dots_run bash -c "curl -qsL 'https://install.pwndbg.re' | sh -s -- -t pwndbg-gdb" ;;
esac
