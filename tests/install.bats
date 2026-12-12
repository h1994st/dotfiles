#!/usr/bin/env bats

load helpers

setup() {
  setup_home
  unset DOTS_REPO DOTS_OS
  STUBS="$BATS_TEST_TMPDIR/stubs"
  mkdir -p "$STUBS"
}

# stub NAME: put a command NAME on PATH that only prints its name.
stub() {
  printf '#!/bin/sh\necho "%s $*"\n' "$1" >"$STUBS/$1"
  chmod +x "$STUBS/$1"
}

@test "brew dry run lists both Brewfiles on darwin" {
  run env DOTS_OS=darwin bash "$REPO_ROOT/scripts/brew.sh" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"Brewfile.macos"* ]] || false
}

@test "brew dry run on linux skips the macOS file" {
  run env DOTS_OS=linux bash "$REPO_ROOT/scripts/brew.sh" -n
  [ "$status" -eq 0 ]
  [[ "$output" != *"Brewfile.macos"* ]] || false
}

@test "brew --upgrade adds brew upgrade" {
  run bash "$REPO_ROOT/scripts/brew.sh" -n --upgrade
  [[ "$output" == *"brew upgrade"* ]] || false
}

@test "rustup is skipped when installed" {
  stub rustup
  run env PATH="$STUBS:/usr/bin:/bin" bash "$REPO_ROOT/scripts/rustup.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"already installed"* ]] || false
}

@test "rustup dry run shows the installer" {
  run env PATH="/usr/bin:/bin" bash "$REPO_ROOT/scripts/rustup.sh" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *would* ]] || false
  [[ "$output" == *"sh.rustup.rs"* ]] || false
  [[ "$output" == *"--no-modify-path"* ]] || false
}

@test "pwndbg dry run on darwin uses the lldb tap" {
  run env DOTS_OS=darwin PATH="/usr/bin:/bin" bash "$REPO_ROOT/scripts/pwndbg.sh" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *would* ]] || false
  [[ "$output" == *"pwndbg/tap/pwndbg-lldb"* ]] || false
}

@test "pwndbg dry run on linux uses the portable installer" {
  run env DOTS_OS=linux PATH="/usr/bin:/bin" bash "$REPO_ROOT/scripts/pwndbg.sh" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"install.pwndbg.re"* ]] || false
}

@test "pwndbg is skipped when installed" {
  stub pwndbg
  run env PATH="$STUBS:/usr/bin:/bin" bash "$REPO_ROOT/scripts/pwndbg.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"already installed"* ]] || false
}
