#!/usr/bin/env bash
# dots brew [-n] [--upgrade]: install the missing Homebrew packages of this OS.
# It does not upgrade installed packages. With --upgrade, it also upgrades the
# packages in the Brewfiles and all other installed packages.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dots_parse_flags "$@"
upgrade=0
for arg in ${DOTS_ARGS[@]+"${DOTS_ARGS[@]}"}; do
  case "$arg" in
    --upgrade) upgrade=1 ;;
    *) printf 'dots brew: unknown option: %s\n' "$arg" >&2; exit 2 ;;
  esac
done

# Without --upgrade, do not upgrade packages that are already installed.
bundle_flags=(--no-upgrade)
[ "$upgrade" = 1 ] && bundle_flags=()

# Read the list on fd 3: brew bundle reads stdin and would eat the list.
while IFS= read -r brewfile <&3; do
  dots_run brew bundle install ${bundle_flags[@]+"${bundle_flags[@]}"} --file="$brewfile"
done 3< <(dots_brewfiles)

if [ "$upgrade" = 1 ]; then
  dots_run brew upgrade
fi
