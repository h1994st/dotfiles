#!/usr/bin/env bats

load helpers

setup() {
  setup_home
  unset DOTS_OS
  make_fixture_repo
  STUBS="$BATS_TEST_TMPDIR/stubs"
  LLVM="$BATS_TEST_TMPDIR/llvm"
  mkdir -p "$STUBS" "$LLVM/bin" "$BATS_TEST_TMPDIR/other"
  # brew stub: "brew --prefix llvm" prints the fake llvm prefix.
  printf '#!/bin/sh\n[ "$1" = --prefix ] && echo "%s"\nexit 0\n' "$LLVM" >"$STUBS/brew"
  printf '#!/bin/sh\n' >"$LLVM/bin/clang"
  printf '#!/bin/sh\n' >"$BATS_TEST_TMPDIR/other/clang"
  chmod +x "$STUBS/brew" "$LLVM/bin/clang" "$BATS_TEST_TMPDIR/other/clang"
}

# doctor_fn FUNCTION: source doctor.sh, run one check, print DOCTOR_FAILS last.
doctor_fn() {
  bash -c ". '$DOTS_REPO/scripts/doctor.sh'; $1; echo \"fails=\$DOCTOR_FAILS\""
}

@test "links ok after link" {
  bash "$DOTS_REPO/scripts/link.sh" >/dev/null
  run doctor_fn check_links
  [[ "${lines[0]}" == ok* ]]
  [[ "$output" == *"fails=0"* ]]
}

@test "regular file instead of link fails" {
  bash "$DOTS_REPO/scripts/link.sh" >/dev/null
  rm "$HOME/.a"
  printf 'x\n' >"$HOME/.a"
  run doctor_fn check_links
  [[ "${lines[0]}" == fail* ]]
  [[ "${lines[0]}" == *"~/.a"* ]]
  [[ "$output" == *"fails=1"* ]]
}

@test "linux needs llvm clang" {
  run env DOTS_OS=linux PATH="$STUBS:$BATS_TEST_TMPDIR/other:/usr/bin:/bin" bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_llvm_path"
  [[ "$output" == fail* ]]
  run env DOTS_OS=linux PATH="$STUBS:$LLVM/bin:$BATS_TEST_TMPDIR/other:/usr/bin:/bin" bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_llvm_path"
  [[ "$output" == ok* ]]
}

@test "macos rejects llvm on PATH" {
  run env DOTS_OS=darwin PATH="$STUBS:$LLVM/bin:/usr/bin:/bin" bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_llvm_path"
  [[ "$output" == fail* ]]
  run env DOTS_OS=darwin PATH="$STUBS:/usr/bin:/bin" bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_llvm_path"
  [[ "$output" == ok* ]]
}

@test "missing git email warns" {
  run env GIT_CONFIG_NOSYSTEM=1 bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_git_email; echo fails=\$DOCTOR_FAILS"
  [[ "${lines[0]}" == warn* ]]
  [[ "$output" == *"fails=0"* ]]
}

@test "vim-conf clone warns" {
  git init -q "$HOME/.vim"
  git -C "$HOME/.vim" remote add origin https://github.com/x/vim-conf.git
  run doctor_fn check_vim_conf
  [[ "${lines[0]}" == warn* ]]
}

@test "doctor exits 1 on a failure" {
  run bash "$DOTS_REPO/scripts/doctor.sh"
  [ "$status" -eq 1 ]
}
