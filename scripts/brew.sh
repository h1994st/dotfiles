#!/usr/bin/env bash
# dots brew [-n] [--upgrade]: install the Homebrew packages of this OS.
# With --upgrade, also upgrade all installed packages.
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

while IFS= read -r brewfile; do
  dots_run brew bundle install --file="$brewfile"
done < <(dots_brewfiles)

if [ "$upgrade" = 1 ]; then
  dots_run brew upgrade
fi
