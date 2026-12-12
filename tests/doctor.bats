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
  [[ "${lines[0]}" == ok* ]] || false
  [[ "$output" == *"fails=0"* ]] || false
}

@test "regular file instead of link fails" {
  bash "$DOTS_REPO/scripts/link.sh" >/dev/null
  rm "$HOME/.a"
  printf 'x\n' >"$HOME/.a"
  run doctor_fn check_links
  [[ "${lines[0]}" == fail* ]] || false
  [[ "${lines[0]}" == *"~/.a"* ]] || false
  [[ "$output" == *"fails=1"* ]] || false
}

@test "linux needs llvm clang" {
  run env DOTS_OS=linux PATH="$STUBS:$BATS_TEST_TMPDIR/other:/usr/bin:/bin" bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_llvm_path"
  [[ "$output" == fail* ]] || false
  run env DOTS_OS=linux PATH="$STUBS:$LLVM/bin:$BATS_TEST_TMPDIR/other:/usr/bin:/bin" bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_llvm_path"
  [[ "$output" == ok* ]] || false
}

@test "macos rejects llvm on PATH" {
  run env DOTS_OS=darwin PATH="$STUBS:$LLVM/bin:/usr/bin:/bin" bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_llvm_path"
  [[ "$output" == fail* ]] || false
  run env DOTS_OS=darwin PATH="$STUBS:/usr/bin:/bin" bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_llvm_path"
  [[ "$output" == ok* ]] || false
}

@test "missing git email warns" {
  run env GIT_CONFIG_NOSYSTEM=1 bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_git_email; echo fails=\$DOCTOR_FAILS"
  [[ "${lines[0]}" == warn* ]] || false
  [[ "$output" == *"fails=0"* ]] || false
}

@test "vim-conf clone warns" {
  git init -q "$HOME/.vim"
  git -C "$HOME/.vim" remote add origin https://github.com/x/vim-conf.git
  run doctor_fn check_vim_conf
  [[ "${lines[0]}" == warn* ]] || false
  [[ "${lines[0]}" == *"dots vim --migrate"* ]] || false
}

@test "vimrc file fails" {
  printf 'x\n' >"$HOME/.vimrc"
  run doctor_fn check_vimrc_absent
  [[ "${lines[0]}" == fail* ]] || false
  [[ "${lines[0]}" == *"--migrate"* ]] || false
}

@test "no vimrc is ok" {
  run doctor_fn check_vimrc_absent
  [[ "${lines[0]}" == ok* ]] || false
}

@test "missing plugin fails" {
  make_plugin_repo p
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  run doctor_fn check_vim_plugins
  [[ "${lines[0]}" == fail* ]] || false
  [[ "${lines[0]}" == *" p "* ]] || false
}

@test "plugin at another commit fails" {
  make_plugin_repo p
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  bash "$DOTS_REPO/scripts/vim.sh"
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C2"
  run doctor_fn check_vim_plugins
  [[ "${lines[0]}" == fail* ]] || false
}

@test "pinned plugins are ok" {
  make_plugin_repo p
  write_plugin_list "p $PLUGIN_URL $PLUGIN_C1"
  bash "$DOTS_REPO/scripts/vim.sh"
  run doctor_fn check_vim_plugins
  [[ "${lines[0]}" == ok* ]] || false
}

@test "doctor exits 1 on a failure" {
  run bash "$DOTS_REPO/scripts/doctor.sh"
  [ "$status" -eq 1 ]
}

@test "pwndbg on darwin needs gdb and lldb builds" {
  printf '#!/bin/sh\n' >"$STUBS/pwndbg"
  chmod +x "$STUBS/pwndbg"
  run env DOTS_OS=darwin PATH="$STUBS:/usr/bin:/bin" bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_pwndbg"
  [[ "$output" == warn*pwndbg-lldb* ]] || false
  printf '#!/bin/sh\n' >"$STUBS/pwndbg-lldb"
  chmod +x "$STUBS/pwndbg-lldb"
  run env DOTS_OS=darwin PATH="$STUBS:/usr/bin:/bin" bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_pwndbg"
  [[ "$output" == ok* ]] || false
}

@test "ignored files in home do not fail the link check" {
  bash "$DOTS_REPO/scripts/link.sh" >/dev/null
  printf 'x\n' >"$DOTS_REPO/home/..a.swp"
  run doctor_fn check_links
  [[ "${lines[0]}" == ok* ]] || false
}

@test "bundle check covers every Brewfile even when brew reads stdin" {
  printf '#!/bin/sh\ncat >/dev/null\nexit 0\n' >"$STUBS/brew"
  chmod +x "$STUBS/brew"
  run env DOTS_OS=darwin PATH="$STUBS:/usr/bin:/bin" bash -c ". '$DOTS_REPO/scripts/doctor.sh'; check_bundle" </dev/null
  [[ "$output" == *"Brewfile.macos"* ]] || false
}

@test "last plugin line without a newline is checked" {
  make_plugin_repo p
  printf 'p %s %s' "$PLUGIN_URL" "$PLUGIN_C1" >"$DOTS_REPO/vim-plugins.txt"
  run doctor_fn check_vim_plugins
  [[ "${lines[0]}" == fail* ]] || false
}

@test "vim-conf machine: links check skips the .vim files" {
  mkdir -p "$DOTS_REPO/home/.vim"
  printf 'new\n' >"$DOTS_REPO/home/.vim/vimrc"
  make_vim_conf_home
  bash "$DOTS_REPO/scripts/link.sh"
  run doctor_fn check_links
  [[ "${lines[0]}" == ok* ]] || false
}
