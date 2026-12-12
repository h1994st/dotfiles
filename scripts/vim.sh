#!/usr/bin/env bash
# dots vim [-n]: install the Vim plugins of vim-plugins.txt, each at its pinned
# commit, in Vim's package folder ~/.vim/pack/dots/start/.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dots_parse_flags "$@"
dots_no_args "dots vim"

start="$HOME/.vim/pack/dots/start"
list="$DOTS_REPO/vim-plugins.txt"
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

if [ ! -f "$list" ]; then
  dots_log fail "missing $list"
  exit 1
fi

while read -r name url commit _ <&3; do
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
  backup_root="$(dots_backup_root)"
  for dir in "$start"/*; do
    [ -e "$dir" ] || continue
    name="$(basename "$dir")"
    case "$names" in *" $name "*) continue ;; esac
    changes=$((changes + 1))
    # shellcheck disable=SC2088 # a literal ~ for display
    say backup "~/.vim/pack/dots/start/$name"
    if [ "$DOTS_DRY_RUN" != 1 ]; then
      mkdir -p "$backup_root/.vim/pack/dots/start"
      mv "$dir" "$backup_root/.vim/pack/dots/start/$name"
    fi
  done
fi

if [ "$changes" -eq 0 ] && [ "$failed" -eq 0 ]; then
  dots_log vim "nothing to do"
fi
exit "$failed"
