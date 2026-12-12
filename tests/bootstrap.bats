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
  # An empty plugin list, so that dots vim does not use the network.
  export DOTS_VIM_PLUGINS="$BATS_TEST_TMPDIR/vim-plugins.txt"
  printf '# none\n' >"$DOTS_VIM_PLUGINS"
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

@test "darwin without Homebrew asks for sudo before the installer" {
  run env DOTS_OS=darwin DOTS_BREW_PATHS=/nonexistent/brew PATH=/usr/bin:/bin "$REPO_ROOT/bootstrap.sh" -n
  [ "$status" -eq 0 ]
  sudo_line=$(printf '%s\n' "$output" | grep -n 'would   sudo -v' | cut -d: -f1)
  install_line=$(printf '%s\n' "$output" | grep -n 'Homebrew/install' | cut -d: -f1)
  [ -n "$sudo_line" ]
  [ -n "$install_line" ]
  [ "$sudo_line" -lt "$install_line" ]
}

# fake_done_machine: a HOME where each step is already done, with rustup and
# cargo only in ~/.cargo/bin, and a brew stub with a fake llvm.
fake_done_machine() {
  mkdir -p "$HOME/.oh-my-zsh" "$HOME/.cargo/bin" "$BATS_TEST_TMPDIR/llvm/bin"
  for cmd in rustup cargo; do
    printf '#!/bin/sh\n' >"$HOME/.cargo/bin/$cmd"
    chmod +x "$HOME/.cargo/bin/$cmd"
  done
  printf 'export PATH="$HOME/.cargo/bin:$PATH"\n' >"$HOME/.cargo/env"
  printf '#!/bin/sh\n' >"$BATS_TEST_TMPDIR/llvm/bin/clang"
  chmod +x "$BATS_TEST_TMPDIR/llvm/bin/clang"
  cat >"$STUBS/brew" <<STUB
#!/bin/sh
case "\$1" in
  shellenv) exit 0 ;;
  --prefix) echo "$BATS_TEST_TMPDIR/llvm" ;;
  *) echo "brew \$*" ;;
esac
STUB
  printf '#!/bin/sh\n"$@"\n' >"$STUBS/sudo"
  printf '#!/bin/sh\nexit 0\n' >"$STUBS/apt-get"
  chmod +x "$STUBS/brew" "$STUBS/sudo" "$STUBS/apt-get"
}

@test "real run on a done machine: doctor sees cargo, and chsh does not run" {
  fake_done_machine
  run env DOTS_OS=darwin SHELL=/bin/bash PATH="$STUBS:/usr/bin:/bin" "$REPO_ROOT/bootstrap.sh"
  [[ "$output" == *"ok      rustup and cargo are on PATH"* ]] || false
  [ ! -e "$BATS_TEST_TMPDIR/chsh-ran" ]
}

@test "real run on linux: doctor sees Homebrew llvm clang" {
  fake_done_machine
  run env DOTS_OS=linux PATH="$STUBS:/usr/bin:/bin" "$REPO_ROOT/bootstrap.sh"
  [[ "$output" == *"ok      clang comes from Homebrew llvm"* ]] || false
}

@test "dry run includes the vim step after link" {
  run env DOTS_OS=darwin "$REPO_ROOT/bootstrap.sh" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"step    link"*"step    vim"*"step    login shell"* ]] || false
}
