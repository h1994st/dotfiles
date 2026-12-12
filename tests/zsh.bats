#!/usr/bin/env bats

load helpers
bats_require_minimum_version 1.5.0

setup() {
  setup_home
  ln -s "$REPO_ROOT/home/.zshrc" "$HOME/.zshrc"
  ln -s "$REPO_ROOT/home/.zshenv" "$HOME/.zshenv"
}

# clean_zsh ARGS...: run zsh with an empty environment and a minimal PATH.
clean_zsh() {
  env -i HOME="$HOME" PATH=/usr/bin:/bin TERM=dumb zsh "$@"
}

@test "zshrc has valid syntax" {
  run zsh -n "$REPO_ROOT/home/.zshrc"
  [ "$status" -eq 0 ]
  run zsh -n "$REPO_ROOT/home/.zshenv"
  [ "$status" -eq 0 ]
}

@test "new shell with no tools prints no error" {
  run --separate-stderr clean_zsh -ic true
  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
}

@test "local file is sourced" {
  printf 'export DOTS_LOCAL_TEST=yes\n' >"$HOME/.zshrc.local"
  run clean_zsh -ic 'echo $DOTS_LOCAL_TEST'
  [ "$status" -eq 0 ]
  [ "${lines[${#lines[@]}-1]}" = "yes" ]
}

@test "local bin is on PATH" {
  run clean_zsh -ic 'echo $PATH'
  [[ "$output" == *"$HOME/.local/bin"* ]] || false
}

@test "no llvm on PATH on macOS" {
  [ "$(uname -s)" = Darwin ] || skip "macOS only"
  run env -i HOME="$HOME" PATH=/usr/bin:/bin TERM=dumb zsh -ic 'echo $PATH'
  [[ "$output" != *"/opt/llvm/bin"* ]] || false
}

@test "no SSLKEYLOGFILE in repo" {
  run grep -c SSLKEYLOGFILE "$REPO_ROOT/home/.zshrc"
  [ "$output" = "0" ]
}

@test "no ngrok in zshrc" {
  run grep -c ngrok "$REPO_ROOT/home/.zshrc"
  [ "$output" = "0" ]
}

@test "Homebrew comes before /usr/local on macOS" {
  [ -x /opt/homebrew/bin/brew ] || skip "needs Homebrew in /opt/homebrew"
  run clean_zsh -ic 'print -l $path'
  brew_line=$(printf '%s\n' "$output" | grep -nx '/opt/homebrew/bin' | head -1 | cut -d: -f1)
  local_line=$(printf '%s\n' "$output" | grep -nx '/usr/local/bin' | head -1 | cut -d: -f1)
  [ -n "$brew_line" ]
  [ -n "$local_line" ]
  [ "$brew_line" -lt "$local_line" ]
}
