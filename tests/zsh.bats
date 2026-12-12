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
  # zsh itself prints this in CI, where there is no terminal. Our files do not.
  errors=$(printf '%s\n' "$stderr" | grep -v "not interactive and can't open terminal" || true)
  [ -z "$errors" ] || { echo "stderr: $errors"; false; }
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

@test "non-interactive zsh gets the environment from zshenv" {
  run clean_zsh -c 'echo "EDITOR=$EDITOR GOPATH=$GOPATH"; print -l $path'
  [ "$status" -eq 0 ]
  [[ "$output" == *"EDITOR=vim GOPATH=$HOME/GoWorkspace"* ]] || false
  [[ "$output" == *"$HOME/.local/bin"* ]] || false
  if [ -x /opt/homebrew/bin/brew ]; then
    [[ "$output" == *"/opt/homebrew/bin"* ]] || false
  fi
}

@test "zshenv.local is sourced in a non-interactive zsh" {
  printf 'export DOTS_ENV_LOCAL_TEST=yes\n' >"$HOME/.zshenv.local"
  run clean_zsh -c 'echo $DOTS_ENV_LOCAL_TEST'
  [ "$output" = "yes" ]
}

@test "login shell on macOS keeps Homebrew before /usr/bin" {
  [ -x /opt/homebrew/bin/brew ] || skip "needs Homebrew in /opt/homebrew"
  run clean_zsh -lic 'print -l $path'
  brew_line=$(printf '%s\n' "$output" | grep -nx '/opt/homebrew/bin' | head -1 | cut -d: -f1)
  usr_line=$(printf '%s\n' "$output" | grep -nx '/usr/bin' | head -1 | cut -d: -f1)
  [ -n "$brew_line" ]
  [ "$brew_line" -lt "$usr_line" ]
}

@test "zshenv prints nothing" {
  run --separate-stderr clean_zsh -c true
  [ -z "$output" ]
  [ -z "$stderr" ]
}

@test "no SSLKEYLOGFILE in zshenv" {
  run grep -c SSLKEYLOGFILE "$REPO_ROOT/home/.zshenv"
  [ "$output" = "0" ]
}

@test "no gotoprojects alias" {
  run grep -c gotoprojects "$REPO_ROOT/home/.zshrc"
  [ "$output" = "0" ]
}
