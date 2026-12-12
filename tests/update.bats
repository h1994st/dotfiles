#!/usr/bin/env bats

load helpers

setup() {
  setup_home
  unset DOTS_OS
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
  BARE="$BATS_TEST_TMPDIR/bare.git"
  CLONE="$BATS_TEST_TMPDIR/clone"
  OTHER="$BATS_TEST_TMPDIR/other"
  git init -q --bare -b main "$BARE"
  git clone -q "$BARE" "$CLONE" 2>/dev/null
  cp -R "$REPO_ROOT/scripts" "$CLONE/scripts"
  mkdir -p "$CLONE/home"
  printf 'a\n' >"$CLONE/home/.a"
  touch "$CLONE/Brewfile" "$CLONE/Brewfile.macos"
  make_plugin_repo p
  printf 'p %s %s\n' "$PLUGIN_URL" "$PLUGIN_C1" >"$CLONE/vim-plugins.txt"
  git -C "$CLONE" add -A
  git -C "$CLONE" commit -q -m "chore: start"
  git -C "$CLONE" push -q -u origin main 2>/dev/null
  export DOTS_REPO="$CLONE"
  # Stubs: brew, omz, and zsh only print what they get.
  STUBS="$BATS_TEST_TMPDIR/stubs"
  mkdir -p "$STUBS"
  for cmd in brew omz zsh; do
    printf '#!/bin/sh\necho "%s $*"\n' "$cmd" >"$STUBS/$cmd"
    chmod +x "$STUBS/$cmd"
  done
  export PATH="$STUBS:$PATH"
}

# push_new_commit SUBJECT: push one new commit from a second clone.
push_new_commit() {
  git clone -q "$BARE" "$OTHER" 2>/dev/null
  printf 'b\n' >"$OTHER/new-file"
  git -C "$OTHER" add -A
  git -C "$OTHER" commit -q -m "$1"
  git -C "$OTHER" push -q 2>/dev/null
}

@test "local changes stop the update" {
  printf 'x\n' >"$CLONE/untracked"
  run bash "$CLONE/scripts/update.sh"
  [ "$status" -eq 1 ]
  [[ "$output" == *"local changes"* ]] || false
}

@test "dry run shows new commits and changes nothing" {
  push_new_commit "feat: new thing"
  before=$(git -C "$CLONE" rev-parse HEAD)
  run bash "$CLONE/scripts/update.sh" -n
  [[ "$output" == *"feat: new thing"* ]] || false
  [[ "$output" == *would* ]] || false
  [ "$(git -C "$CLONE" rev-parse HEAD)" = "$before" ]
  [ ! -e "$HOME/.a" ]
}

@test "real run pulls" {
  push_new_commit "feat: new thing"
  run bash "$CLONE/scripts/update.sh"
  [ "$(git -C "$CLONE" rev-parse HEAD)" = "$(git -C "$BARE" rev-parse main)" ]
  [ -L "$HOME/.a" ]
  [[ "$output" == *"omz update"* ]] || false
}

@test "real run installs the Vim plugins" {
  run bash "$CLONE/scripts/update.sh"
  [ "$(git -C "$HOME/.vim/pack/dots/start/p" rev-parse HEAD)" = "$PLUGIN_C1" ]
}

@test "dry run shows the Vim plugins and installs nothing" {
  run bash "$CLONE/scripts/update.sh" -n
  [[ "$output" == *"would p (new)"* ]] || false
  [ ! -e "$HOME/.vim/pack" ]
}
