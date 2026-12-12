#!/usr/bin/env bash
# dots pwndbg [-n]: install pwndbg. Optional.
# Method from https://github.com/pwndbg/pwndbg (README, "Installation"):
# - macOS: the Homebrew tap, both builds: pwndbg-gdb (command `pwndbg`) and
#   pwndbg-lldb (command `pwndbg-lldb`; only LLDB can debug Mach-O binaries).
# - Linux: the portable installer, GDB build only.
# It does not write to any file in home/.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dots_parse_flags "$@"
dots_no_args "dots pwndbg"

# install_one COMMAND INSTALL...: run INSTALL unless COMMAND is on PATH.
install_one() {
  local cmd="$1"
  shift
  if command -v "$cmd" >/dev/null 2>&1; then
    dots_log pwndbg "$cmd already installed"
  else
    dots_run "$@"
  fi
}

case "$(dots_os)" in
  darwin)
    install_one pwndbg brew install pwndbg/tap/pwndbg-gdb
    install_one pwndbg-lldb brew install pwndbg/tap/pwndbg-lldb
    ;;
  *)
    install_one pwndbg bash -c "curl -qsL 'https://install.pwndbg.re' | sh -s -- -t pwndbg-gdb"
    ;;
esac
