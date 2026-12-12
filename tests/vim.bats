#!/usr/bin/env bats

load helpers

setup() {
  setup_home
  make_fixture_repo
  make_plugin_repo p
  START="$HOME/.vim/pack/dots/start"
}

vimsh() {
  bash "$DOTS_REPO/scripts/vim.sh" "$@"
}

@test "new plugin is cloned at the pinned commit" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  run vimsh
  [ "$status" -eq 0 ]
  [ "$(git -C "$START/p" rev-parse HEAD)" = "$PLUGIN_C1" ]
  [[ "$output" == *"p (new)"* ]] || false
}

@test "second run does nothing" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  vimsh
  run vimsh
  [ "$status" -eq 0 ]
  [ "$output" = "vim     nothing to do" ]
}

@test "changed pin moves the clone" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  vimsh
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C2"
  run vimsh
  [ "$status" -eq 0 ]
  [ "$(git -C "$START/p" rev-parse HEAD)" = "$PLUGIN_C2" ]
}

@test "local changes stop the checkout" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  vimsh
  printf 'mine\n' >"$START/p/file.vim"
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C2"
  run vimsh
  [ "$status" -eq 1 ]
  [[ "$output" == *fail* ]] || false
  [ "$(cat "$START/p/file.vim")" = "mine" ]
}

@test "unknown commit fails and keeps the folder" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  vimsh
  write_plugin_list "p $PLUGIN_URL 0000000000000000000000000000000000000000"
  run vimsh
  [ "$status" -eq 1 ]
  [ "$(git -C "$START/p" rev-parse HEAD)" = "$PLUGIN_C1" ]
}

@test "foreign folder is not touched" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  mkdir -p "$START/p"
  printf 'x\n' >"$START/p/keep"
  run vimsh
  [ "$status" -eq 1 ]
  [[ "$output" == *"not a clone"* ]] || false
  [ -f "$START/p/keep" ]
}

@test "unlisted plugin is moved to the backup folder" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  mkdir -p "$START/old"
  printf 'x\n' >"$START/old/x"
  run vimsh
  [ "$status" -eq 0 ]
  [ ! -e "$START/old" ]
  ls "$HOME"/.dotfiles-backup/*/.vim/pack/dots/start/old/x
}

@test "dry run changes nothing" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  run vimsh -n
  [ "$status" -eq 0 ]
  [[ "$output" == *would* ]] || false
  [ ! -e "$HOME/.vim/pack" ]
}

@test "unknown option fails" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  run vimsh --nope
  [ "$status" -eq 2 ]
}

@test "dots help lists vim" {
  run "$DOTS" help
  [[ "$output" == *"vim "* ]] || false
}

@test "old vim-conf setup is not touched by dots vim" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  make_vim_conf_home
  run vimsh
  [ "$status" -eq 0 ]
  [[ "$output" == *"--migrate"* ]] || false
  [ ! -e "$HOME/.vim/pack" ]
}

@test "migrate moves the old setup and installs the new one" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  mkdir -p "$DOTS_REPO/home/.vim"
  printf 'new\n' >"$DOTS_REPO/home/.vim/vimrc"
  make_vim_conf_home
  run vimsh --migrate
  [ "$status" -eq 0 ]
  [ ! -e "$HOME/.vimrc" ]
  [ ! -L "$HOME/.vimrc" ]
  [ "$(cat "$HOME"/.dotfiles-backup/*/.vim/vimrc)" = "old" ]
  [ -L "$(echo "$HOME"/.dotfiles-backup/*/.vimrc)" ]
  [ "$(readlink "$HOME/.vim/vimrc")" = "$DOTS_REPO/home/.vim/vimrc" ]
  [ "$(git -C "$START/p" rev-parse HEAD)" = "$PLUGIN_C1" ]
}

@test "migrate dry run changes nothing" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  make_vim_conf_home
  run vimsh --migrate -n
  [ "$status" -eq 0 ]
  [[ "$output" == *would* ]] || false
  [ "$(cat "$HOME/.vim/vimrc")" = "old" ]
  [ -L "$HOME/.vimrc" ]
}

@test "migrate moves a vimrc that is not from vim-conf" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  printf 'distro\n' >"$HOME/.vimrc"
  run vimsh --migrate
  [ "$status" -eq 0 ]
  [ ! -e "$HOME/.vimrc" ]
  [ "$(cat "$HOME"/.dotfiles-backup/*/.vimrc)" = "distro" ]
}

@test "last list line without a newline is read" {
  printf 'p %s %s' "$PLUGIN_URL" "$PLUGIN_C1" >"$DOTS_REPO/vim-plugins.txt"
  run vimsh
  [ "$status" -eq 0 ]
  [ "$(git -C "$START/p" rev-parse HEAD)" = "$PLUGIN_C1" ]
}

@test "new clone with a bad commit is removed" {
  write_plugin_list "p $PLUGIN_URL 1111111111111111111111111111111111111111"
  run vimsh
  [ "$status" -eq 1 ]
  [ ! -e "$START/p" ]
}

@test "migrate dry run shows the vimrc link" {
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  mkdir -p "$DOTS_REPO/home/.vim"
  printf 'new\n' >"$DOTS_REPO/home/.vim/vimrc"
  make_vim_conf_home
  run vimsh --migrate -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"would ~/.vim/vimrc (new)"* ]] || false
  [[ "$output" != *"skip"* ]] || false
  [ ! -e "$HOME/.dotfiles-backup" ]
}
