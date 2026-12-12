#!/usr/bin/env bash
# check-private.sh [DIR]: fail if a file in DIR (default: home/) contains a
# private value: a /Users/<name> or /home/<name> path, an email address, the
# cmux byCwd key, or the hostname of this machine. An app can write through a
# symlink, so this check stops private data before it goes into a commit.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dir="${1:-$DOTS_REPO/home}"
found=0

# report REASON: print each grep match (file:line:text) from stdin.
report() {
  local reason="$1" match
  while IFS= read -r match; do
    printf 'private %s: %s\n' "${match%%:*}:$(printf '%s' "${match#*:}" | cut -d: -f1)" "$reason"
    found=1
  done
}

scan() {
  grep -rnE "$1" "$dir" 2>/dev/null || true
}

report "/Users/<name> path" < <(scan '/Users/[A-Za-z0-9_.-]+')
report "/home/<name> path" < <(scan '/home/[A-Za-z0-9_.-]+' | grep -vE ':[0-9]+:.*/home/linuxbrew' || true)
report "email address" < <(scan '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}')
report "cmux byCwd key" < <(scan 'byCwd')

# The repository cannot list hostnames, so check the name of this machine.
for host in "$(hostname -s 2>/dev/null || true)" "$(scutil --get LocalHostName 2>/dev/null || true)"; do
  [ -n "$host" ] || continue
  report "hostname of this machine" < <(grep -rniwF -- "$host" "$dir" 2>/dev/null || true)
done

exit "$found"
