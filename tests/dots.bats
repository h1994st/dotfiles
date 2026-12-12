#!/usr/bin/env bats

load helpers

setup() {
  setup_home
  unset DOTS_REPO DOTS_OS
}

@test "dots cd prints the repository path" {
  run "$DOTS" cd
  [ "$status" -eq 0 ]
  [ "$output" = "$REPO_ROOT" ]
}

@test "dots works through a symlink from another folder" {
  ln -s "$DOTS" "$BATS_TEST_TMPDIR/dots"
  cd /tmp
  run "$BATS_TEST_TMPDIR/dots" cd
  [ "$status" -eq 0 ]
  [ "$output" = "$REPO_ROOT" ]
}

@test "dots help lists the subcommands" {
  run "$DOTS" help
  [ "$status" -eq 0 ]
  for cmd in update link doctor brew rustup pwndbg cd help; do
    [[ "$output" == *"$cmd"* ]] || false
  done
}

@test "unknown subcommand fails" {
  run "$DOTS" nope
  [ "$status" -eq 2 ]
  [[ "$output" == *"unknown command: nope"* ]] || false
}

@test "dots_os honors DOTS_OS" {
  run env DOTS_OS=linux bash -c "source '$REPO_ROOT/scripts/lib.sh'; dots_os"
  [ "$status" -eq 0 ]
  [ "$output" = "linux" ]
}

@test "dots_run in dry run prints and does not run" {
  run env DOTS_DRY_RUN=1 bash -c "source '$REPO_ROOT/scripts/lib.sh'; dots_run touch '$BATS_TEST_TMPDIR/x'"
  [ "$status" -eq 0 ]
  [[ "$output" == *would* ]] || false
  [[ "$output" == *touch* ]] || false
  [ ! -e "$BATS_TEST_TMPDIR/x" ]
}

@test "dots_brewfiles on linux has only Brewfile" {
  run env DOTS_OS=linux bash -c "source '$REPO_ROOT/scripts/lib.sh'; dots_brewfiles"
  [ "${#lines[@]}" -eq 1 ]
  [[ "${lines[0]}" == */Brewfile ]] || false
  run env DOTS_OS=darwin bash -c "source '$REPO_ROOT/scripts/lib.sh'; dots_brewfiles"
  [ "${#lines[@]}" -eq 2 ]
  [[ "${lines[1]}" == */Brewfile.macos ]] || false
}
