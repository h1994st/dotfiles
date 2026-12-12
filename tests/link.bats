#!/usr/bin/env bats

load helpers

setup() {
  setup_home
  make_fixture_repo
}

link() {
  bash "$DOTS_REPO/scripts/link.sh" "$@"
}

@test "new files get symlinks" {
  run link
  [ "$status" -eq 0 ]
  [ -L "$HOME/.a" ]
  [ "$(readlink "$HOME/.a")" = "$DOTS_REPO/home/.a" ]
  [ "$(readlink "$HOME/.config/x/y")" = "$DOTS_REPO/home/.config/x/y" ]
  [[ "$output" == *"~/.a (new)"* ]] || false
}

@test "existing file is backed up" {
  printf 'old\n' >"$HOME/.a"
  run link
  [ "$status" -eq 0 ]
  [ "$(cat "$HOME"/.dotfiles-backup/*/.a)" = "old" ]
  [ -L "$HOME/.a" ]
  [[ "$output" == *"backup  ~/.a"* ]] || false
}

@test "existing symlink elsewhere is moved, not followed" {
  printf 'keep\n' >"$BATS_TEST_TMPDIR/elsewhere"
  ln -s "$BATS_TEST_TMPDIR/elsewhere" "$HOME/.a"
  run link
  [ "$status" -eq 0 ]
  backup=$(echo "$HOME"/.dotfiles-backup/*/.a)
  [ -L "$backup" ]
  [ "$(readlink "$backup")" = "$BATS_TEST_TMPDIR/elsewhere" ]
  [ "$(cat "$BATS_TEST_TMPDIR/elsewhere")" = "keep" ]
  [ "$(readlink "$HOME/.a")" = "$DOTS_REPO/home/.a" ]
}

@test "existing directory is backed up" {
  mkdir -p "$HOME/.config/x/y"
  printf 'in\n' >"$HOME/.config/x/y/inner"
  run link
  [ "$status" -eq 0 ]
  [ "$(cat "$HOME"/.dotfiles-backup/*/.config/x/y/inner)" = "in" ]
  [ -L "$HOME/.config/x/y" ]
}

@test "second run does nothing" {
  printf 'old\n' >"$HOME/.a"
  link
  before=$(ls "$HOME/.dotfiles-backup" | wc -l)
  sleep 1
  run link
  [ "$status" -eq 0 ]
  [ "$output" = "link    nothing to do" ]
  [ "$(ls "$HOME/.dotfiles-backup" | wc -l)" -eq "$before" ]
}

@test "dry run changes nothing" {
  printf 'old\n' >"$HOME/.a"
  run link -n
  [ "$status" -eq 0 ]
  [[ "$output" == *would* ]] || false
  [ ! -L "$HOME/.a" ]
  [ "$(cat "$HOME/.a")" = "old" ]
  [ ! -e "$HOME/.config/x/y" ]
  [ ! -e "$HOME/.dotfiles-backup" ]
}

@test "unknown option fails and changes nothing" {
  run link --dryrun
  [ "$status" -eq 2 ]
  [[ "$output" == *"unknown option: --dryrun"* ]] || false
  [ ! -e "$HOME/.a" ]
}

@test "ignored files in home are not linked" {
  printf 'x\n' >"$DOTS_REPO/home/.DS_Store"
  printf 'x\n' >"$DOTS_REPO/home/..a.swp"
  run link
  [ "$status" -eq 0 ]
  [ ! -e "$HOME/.DS_Store" ]
  [ ! -e "$HOME/..a.swp" ]
  [ -L "$HOME/.a" ]
}

@test "old vim-conf setup is not touched by link" {
  mkdir -p "$DOTS_REPO/home/.vim"
  printf 'new\n' >"$DOTS_REPO/home/.vim/vimrc"
  make_vim_conf_home
  run link
  [ "$status" -eq 0 ]
  [ ! -L "$HOME/.vim/vimrc" ]
  [ "$(cat "$HOME/.vim/vimrc")" = "old" ]
  [[ "$output" == *"dots vim --migrate"* ]] || false
  [ -L "$HOME/.a" ]
}
