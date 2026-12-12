#!/usr/bin/env bash
# dots vim [-n] [--migrate]: install the Vim plugins of vim-plugins.txt, each
# at its pinned commit, in Vim's package folder ~/.vim/pack/dots/start/.
# --migrate: first move an old setup (~/.vimrc, and ~/.vim if it is a clone of
# vim-conf) to the backup folder, then link and install. Without --migrate,
# an old vim-conf setup is not changed.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dots_parse_flags "$@"
migrate=0
for arg in ${DOTS_ARGS[@]+"${DOTS_ARGS[@]}"}; do
  case "$arg" in
    --migrate) migrate=1 ;;
    *) printf 'dots vim: unknown option: %s\n' "$arg" >&2; exit 2 ;;
  esac
done
dry_flag=()
[ "$DOTS_DRY_RUN" = 1 ] && dry_flag=(-n)

start="$HOME/.vim/pack/dots/start"
list="$(dots_vim_plugins)"
changes=0
failed=0
names=" "

# say TAG TEXT: log one action, with "would" in front in a dry run.
say() {
  if [ "$DOTS_DRY_RUN" = 1 ]; then
    dots_log "$1" "would $2"
  else
    dots_log "$1" "$2"
  fi
}

fail() {
  dots_log fail "$*"
  failed=1
}

# helptags DIR: make the help tags of a plugin, if Vim is installed.
helptags() {
  if [ -d "$1/doc" ] && command -v vim >/dev/null 2>&1; then
    vim -u NONE -i NONE -es -c "helptags $1/doc" -c q </dev/null >/dev/null 2>&1 || true
  fi
}

# install NAME URL COMMIT: make ~/.vim/pack/dots/start/NAME a clone of URL at
# COMMIT.
install() {
  local name="$1" url="$2" commit="$3" dir="$start/$1"

  if [ ! -e "$dir" ]; then
    changes=$((changes + 1))
    say vim "$name (new)"
    [ "$DOTS_DRY_RUN" = 1 ] && return 0
    mkdir -p "$start"
    if git clone -q "$url" "$dir" &&
      git -C "$dir" -c advice.detachedHead=false checkout -q "$commit"; then
      helptags "$dir"
    else
      # Do not keep a clone at an unpinned commit.
      rm -rf "$dir"
      fail "$name: cannot clone $url at $commit"
    fi
    return 0
  fi

  if [ "$(git -C "$dir" remote get-url origin 2>/dev/null || true)" != "$url" ]; then
    fail "$name: ~/.vim/pack/dots/start/$name is not a clone of $url"
    return 0
  fi

  [ "$(git -C "$dir" rev-parse HEAD 2>/dev/null || true)" = "$commit" ] && return 0

  changes=$((changes + 1))
  say vim "$name -> ${commit:0:12}"
  [ "$DOTS_DRY_RUN" = 1 ] && return 0
  if ! git -C "$dir" -c advice.detachedHead=false checkout -q "$commit" 2>/dev/null; then
    if ! { git -C "$dir" fetch -q 2>/dev/null &&
      git -C "$dir" -c advice.detachedHead=false checkout -q "$commit" 2>/dev/null; }; then
      fail "$name: cannot check out $commit (unknown commit, or local changes)"
      return 0
    fi
  fi
  helptags "$dir"
}

# move_to_backup PATH SHOWN: move PATH (a file, folder, or symlink) to the
# backup folder of this run.
backup_root="$(dots_backup_root)"
move_to_backup() {
  changes=$((changes + 1))
  say backup "$2"
  if [ "$DOTS_DRY_RUN" != 1 ]; then
    mkdir -p "$(dirname "$backup_root/${1#"$HOME/"}")"
    mv "$1" "$backup_root/${1#"$HOME/"}"
  fi
}

if [ "$migrate" = 1 ]; then
  if [ -e "$HOME/.vimrc" ] || [ -L "$HOME/.vimrc" ]; then
    # shellcheck disable=SC2088 # a literal ~ for display
    move_to_backup "$HOME/.vimrc" "~/.vimrc"
  fi
  if dots_is_vim_conf "$HOME/.vim"; then
    # shellcheck disable=SC2088 # a literal ~ for display
    move_to_backup "$HOME/.vim" "~/.vim (old vim-conf setup)"
  fi
  if [ "$DOTS_DRY_RUN" = 1 ] && dots_is_vim_conf "$HOME/.vim"; then
    DOTS_VIM_MOVED=1 bash "$DOTS_REPO/scripts/link.sh" -n
  else
    bash "$DOTS_REPO/scripts/link.sh" ${dry_flag[@]+"${dry_flag[@]}"}
  fi
elif dots_is_vim_conf "$HOME/.vim"; then
  # shellcheck disable=SC2088 # a literal ~ for display
  dots_log skip "~/.vim: old vim-conf setup (run: dots vim --migrate)"
  exit 0
fi

if [ ! -f "$list" ]; then
  dots_log fail "missing $list"
  exit 1
fi

# "|| [ -n ... ]": also read a last line that has no newline.
while read -r name url commit _ <&3 || [ -n "${name:-}" ]; do
  case "$name" in '' | '#'*) continue ;; esac
  if [ -z "${url:-}" ] || [ -z "${commit:-}" ]; then
    fail "bad line in vim-plugins.txt: $name"
    continue
  fi
  names="$names$name "
  install "$name" "$url" "$commit"
done 3<"$list"

# Plugin folders that are not in the list go to the backup folder.
if [ -d "$start" ]; then
  for dir in "$start"/*; do
    [ -e "$dir" ] || continue
    name="$(basename "$dir")"
    case "$names" in *" $name "*) continue ;; esac
    # shellcheck disable=SC2088 # a literal ~ for display
    move_to_backup "$dir" "~/.vim/pack/dots/start/$name"
  done
fi

if [ "$changes" -eq 0 ] && [ "$failed" -eq 0 ]; then
  dots_log vim "nothing to do"
fi
exit "$failed"
