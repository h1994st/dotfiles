#!/usr/bin/env bats

load helpers

setup() {
  setup_home
  unset DOTS_REPO DOTS_OS
  STUBS="$BATS_TEST_TMPDIR/stubs"
  mkdir -p "$STUBS"
  # brew stub: prints its arguments; "shellenv" prints nothing.
  printf '#!/bin/sh\n[ "$1" = shellenv ] && exit 0\necho "brew $*"\n' >"$STUBS/brew"
  # chsh stub: leaves a marker file if it runs.
  printf '#!/bin/sh\ntouch "%s/chsh-ran"\n' "$BATS_TEST_TMPDIR" >"$STUBS/chsh"
  chmod +x "$STUBS/brew" "$STUBS/chsh"
  export PATH="$STUBS:$PATH"
}

@test "dry run on darwin prints the plan and changes nothing" {
  run env DOTS_OS=darwin "$REPO_ROOT/bootstrap.sh" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"Brewfile.macos"* ]] || false
  [[ "$output" == *"rustup"* ]] || false
  [[ "$output" == *"link"* ]] || false
  [[ "$output" == *"doctor"* ]] || false
  [[ "$output" != *"apt-get"* ]] || false
  [ -z "$(ls -A "$HOME")" ]
}

@test "dry run on linux includes apt" {
  run env DOTS_OS=linux "$REPO_ROOT/bootstrap.sh" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"apt-get"* ]] || false
  [[ "$output" != *"Brewfile.macos"* ]] || false
}

@test "chsh is printed, not run" {
  run env DOTS_OS=darwin SHELL=/bin/bash "$REPO_ROOT/bootstrap.sh" -n
  [[ "$output" == *"chsh"* ]] || false
  [ ! -e "$BATS_TEST_TMPDIR/chsh-ran" ]
}

@test "unknown option fails before any step" {
  run env DOTS_OS=darwin "$REPO_ROOT/bootstrap.sh" --dry
  [ "$status" -eq 2 ]
  [[ "$output" != *"step"* ]] || false
}
