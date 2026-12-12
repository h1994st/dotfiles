#!/usr/bin/env bash
# dots link [-n]: make a symlink in $HOME for each file in home/.
# An existing file, folder, or other symlink moves to a backup folder first.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dots_parse_flags "$@"
dots_no_args "dots link"

backup_root="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
changes=0

# say TAG TEXT: log one action, with "would" in front in a dry run.
say() {
  if [ "$DOTS_DRY_RUN" = 1 ]; then
    dots_log "$1" "would $2"
  else
    dots_log "$1" "$2"
  fi
}

while IFS= read -r source; do
  rel="${source#"$DOTS_REPO/home/"}"
  target="$HOME/$rel"
  # shellcheck disable=SC2088 # a literal ~ for display
  shown="~/$rel"

  if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
    continue
  fi
  changes=$((changes + 1))

  if [ -e "$target" ] || [ -L "$target" ]; then
    say backup "$shown"
    if [ "$DOTS_DRY_RUN" != 1 ]; then
      mkdir -p "$(dirname "$backup_root/$rel")"
      mv "$target" "$backup_root/$rel"
    fi
    say link "$shown"
  else
    say link "$shown (new)"
  fi

  if [ "$DOTS_DRY_RUN" != 1 ]; then
    mkdir -p "$(dirname "$target")"
    ln -s "$source" "$target"
  fi
done < <(find "$DOTS_REPO/home" \( -type f -o -type l \) | LC_ALL=C sort)

if [ "$changes" -eq 0 ]; then
  dots_log link "nothing to do"
fi
