#!/usr/bin/env bats

load helpers

setup() {
  command -v vim >/dev/null || skip "vim is not installed"
  setup_home
  mkdir -p "$HOME/.vim"
  ln -s "$REPO_ROOT/home/.vim/vimrc" "$HOME/.vim/vimrc"
}

# vim_eval EXPR [FILE]: start Vim headless with the test HOME, print EXPR.
vim_eval() {
  local out="$BATS_TEST_TMPDIR/out"
  rm -f "$out"
  # Normal mode without a terminal: -es would skip the vimrc and plugins.
  env HOME="$HOME" vim -i NONE -X --not-a-term \
    -c "redir! > $out" -c "silent echo $1" -c 'redir END' -c 'qa!' ${2:-} </dev/null >/dev/null 2>&1 || true
  tr -d '\n' <"$out"
}

# vim_errors: exit 1 if starting Vim set an error message.
vim_errors() {
  env HOME="$HOME" vim -i NONE -X --not-a-term \
    -c 'if v:errmsg != "" | cquit | endif' -c 'qa!' </dev/null >/dev/null 2>&1
}

fake_theme() {
  mkdir -p "$HOME/.vim/pack/dots/start/catppuccin/colors"
  printf "hi clear\nlet g:colors_name = 'catppuccin_mocha'\n" >"$HOME/.vim/pack/dots/start/catppuccin/colors/catppuccin_mocha.vim"
}

@test "vimrc starts with no error and no plugins" {
  run vim_errors
  [ "$status" -eq 0 ]
}

@test "theme loads when the plugin is there" {
  fake_theme
  [ "$(vim_eval g:colors_name)" = "catppuccin_mocha" ]
}

@test "state folders are made and used" {
  [ "$(vim_eval '&undofile')" = "1" ]
  [ -d "$HOME/.vim/swap" ]
  [ -d "$HOME/.vim/backup" ]
  [ -d "$HOME/.vim/undo" ]
  # Vim shows the real path; on macOS /var is a symlink to /private/var.
  [[ "$(vim_eval '&directory')" == "$(cd "$HOME" && pwd -P)/.vim/swap//"* ]] || false
}

@test "root keeps the owner's vim folder clean" {
  export SUDO_USER=someone
  [ "$(vim_eval '&undofile')" = "0" ]
  [ "$(vim_eval '&backup')" = "0" ]
  [[ "$(vim_eval '&directory')" == "/var/tmp//"* ]] || false
  [ ! -e "$HOME/.vim/swap" ]
  [ ! -e "$HOME/.vim/backup" ]
  [ ! -e "$HOME/.vim/undo" ]
}

@test "root makes no viminfo file" {
  env HOME="$HOME" SUDO_USER=someone vim -X --not-a-term -c 'qa!' </dev/null >/dev/null 2>&1
  [ ! -e "$HOME/.viminfo" ]
}

@test "temp files leave no backup or undo copy" {
  local f
  f="$(mktemp /var/tmp/dots-vimrc-test.XXXXXX)"
  env HOME="$HOME" vim -i NONE -X --not-a-term -c 'call setline(1, "x")' -c 'w' -c 'qa!' "$f" </dev/null >/dev/null 2>&1
  rm -f "$f"
  [ -z "$(ls -A "$HOME/.vim/backup")" ]
  [ -z "$(ls -A "$HOME/.vim/undo")" ]
}

@test "files in TMPDIR leave no undo copy" {
  local tmp
  tmp="$(mktemp -d)"
  env TMPDIR="$tmp/" HOME="$HOME" vim -i NONE -X --not-a-term -c 'call setline(1, "x")' -c 'w' -c 'qa!' "$tmp/f.txt" </dev/null >/dev/null 2>&1
  rm -rf "$tmp"
  [ -z "$(ls -A "$HOME/.vim/undo")" ]
}

@test "normal files keep undo history when TMPDIR is not set" {
  # Run the write event for a path outside each temp folder. (The test HOME
  # itself is in /tmp on Linux.)
  local out="$BATS_TEST_TMPDIR/out"
  env -u TMPDIR HOME="$HOME" vim -i NONE -X --not-a-term \
    -c 'doautocmd BufWritePre /srv/dots-test/f.txt' \
    -c "redir! > $out" -c 'silent echo &undofile' -c 'redir END' -c 'qa!' </dev/null >/dev/null 2>&1
  [ "$(tr -d '\n' <"$out")" = "1" ]
}

@test "status line ends with a space, not a backslash" {
  [ "$(vim_eval "(&statusline[-1:] ==# ' ')")" = "1" ]
}

@test "general settings" {
  [ "$(vim_eval '&number')" = "1" ]
  [ "$(vim_eval '&expandtab')" = "1" ]
  [ "$(vim_eval '&shiftwidth')" = "4" ]
  [ "$(vim_eval '&colorcolumn')" = "80" ]
  [ "$(vim_eval '&mouse')" = "a" ]
  [ "$(vim_eval '&laststatus')" = "2" ]
  [ "$(vim_eval '&signcolumn')" = "yes" ]
}

@test "python uses 2 spaces" {
  [ "$(vim_eval '&shiftwidth' "$BATS_TEST_TMPDIR/x.py")" = "2" ]
}

@test "F2 toggles NERDTree" {
  [[ "$(vim_eval "maparg('<F2>', 'n')")" == *NERDTreeToggle* ]] || false
}

@test "vimconfig opens the new vimrc" {
  grep -q 'alias vimconfig="vim ~/.vim/vimrc"' "$REPO_ROOT/home/.zshrc"
}

@test "SUDO_EDITOR is vim" {
  ln -s "$REPO_ROOT/home/.zshenv" "$HOME/.zshenv"
  run clean_zsh -c 'echo $SUDO_EDITOR'
  [ "$output" = "vim" ]
}

@test "ghostty forwards the terminal over SSH" {
  grep -qx 'shell-integration-features = ssh-terminfo,ssh-env' "$REPO_ROOT/home/.config/ghostty/config"
}
