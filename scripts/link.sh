#!/usr/bin/env bash
# dots link [-n]: make a symlink in $HOME for each file in home/.
# An existing file, folder, or other symlink moves to a backup folder first.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dots_parse_flags "$@"
dots_no_args "dots link"

backup_root="$(dots_backup_root)"
changes=0

# An old vim-conf setup in ~/.vim: do not touch it. Only dots vim --migrate
# replaces it.
# DOTS_VIM_MOVED=1 (set only by "dots vim --migrate -n"): act as if the old
# ~/.vim is already in the backup folder, so that the preview is correct.
vim_moved="${DOTS_VIM_MOVED:-0}"
old_vim=0
if [ "$vim_moved" != 1 ] && dots_is_vim_conf "$HOME/.vim"; then
  old_vim=1
  # shellcheck disable=SC2088 # a literal ~ for display
  dots_log skip "~/.vim: old vim-conf setup (run: dots vim --migrate)"
fi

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

  gone=0
  case "$rel" in
    .vim/*)
      [ "$old_vim" = 1 ] && continue
      gone="$vim_moved"
      ;;
  esac

  if [ "$gone" = 0 ] && [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
    continue
  fi
  changes=$((changes + 1))

  if [ "$gone" = 0 ] && { [ -e "$target" ] || [ -L "$target" ]; }; then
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
done < <(dots_home_files)

if [ "$changes" -eq 0 ]; then
  dots_log link "nothing to do"
fi
