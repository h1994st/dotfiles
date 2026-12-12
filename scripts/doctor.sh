#!/usr/bin/env bash
# dots doctor: diagnose the setup of this machine. Read-only.
# Run it to do all checks (exit 1 if one check fails), or source it to get
# the check functions.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

DOCTOR_FAILS=0

check_ok() { dots_log ok "$*"; }
check_warn() { dots_log warn "$*"; }
check_fail() {
  dots_log fail "$*"
  DOCTOR_FAILS=$((DOCTOR_FAILS + 1))
}

has() { command -v "$1" >/dev/null 2>&1; }

# shellcheck disable=SC2088 # a literal ~ for display
check_links() {
  local source rel target bad=0 count=0
  while IFS= read -r source; do
    rel="${source#"$DOTS_REPO/home/"}"
    target="$HOME/$rel"
    count=$((count + 1))
    if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
      continue
    fi
    bad=1
    if [ -L "$target" ]; then
      check_fail "~/$rel points to $(readlink "$target"), not the repository (run: dots link)"
    elif [ -e "$target" ]; then
      check_fail "~/$rel is a normal file or folder, not a symlink (run: dots link)"
    else
      check_fail "~/$rel is missing (run: dots link)"
    fi
  done < <(dots_home_files)
  if [ "$bad" = 0 ]; then
    check_ok "symlinks: all $count files are linked"
  fi
}

check_homebrew() {
  if has brew; then check_ok "Homebrew is installed"; else check_fail "Homebrew is not installed (run: bootstrap.sh)"; fi
}

check_bundle() {
  has brew || return 0
  local brewfile
  # Read the list on fd 3: brew bundle reads stdin and would eat the list.
  while IFS= read -r brewfile <&3; do
    if brew bundle check --no-upgrade --file="$brewfile" >/dev/null 2>&1; then
      check_ok "packages of $(basename "$brewfile") are installed"
    else
      check_fail "packages of $(basename "$brewfile") are missing (run: dots brew)"
    fi
  done 3< <(dots_brewfiles)
}

check_tools() {
  local tool missing=""
  for tool in just gh git uv fnm node go jq; do
    has "$tool" || missing="$missing $tool"
  done
  if [ -z "$missing" ]; then
    check_ok "tools are on PATH"
  else
    check_fail "not on PATH:$missing"
  fi
}

check_llvm_path() {
  local prefix=""
  has brew && prefix="$(brew --prefix llvm 2>/dev/null || true)"
  if [ "$(dots_os)" = linux ]; then
    if [ -n "$prefix" ] && [ "$(command -v clang 2>/dev/null || true)" = "$prefix/bin/clang" ]; then
      check_ok "clang comes from Homebrew llvm"
    else
      check_fail "clang does not come from Homebrew llvm (open a new shell, or run: dots brew)"
    fi
  elif [ -n "$prefix" ] && case ":$PATH:" in *":$prefix/bin:"*) true ;; *) false ;; esac; then
    check_fail "Homebrew llvm is on PATH; on macOS it must not be"
  else
    check_ok "Homebrew llvm is not on PATH"
  fi
}

check_rust() {
  if has rustup && has cargo; then check_ok "rustup and cargo are on PATH"; else check_fail "rustup or cargo is not on PATH (run: dots rustup)"; fi
}

check_omz() {
  if [ -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]; then check_ok "oh-my-zsh is installed"; else check_fail "oh-my-zsh is not installed (run: bootstrap.sh)"; fi
}

check_shell() {
  local user shell=""
  user="$(id -un)"
  if [ "$(dots_os)" = darwin ] && has dscl; then
    shell="$(dscl . -read "/Users/$user" UserShell 2>/dev/null | awk '{print $2}')"
  elif has getent; then
    shell="$(getent passwd "$user" | cut -d: -f7)"
  fi
  shell="${shell:-${SHELL:-}}"
  case "$shell" in
    */zsh) check_ok "login shell is zsh" ;;
    *) check_warn "login shell is ${shell:-unknown}, not zsh (run: chsh -s \"\$(command -v zsh)\")" ;;
  esac
}

check_git_email() {
  if [ -n "$(git config --global --includes user.email 2>/dev/null || true)" ]; then
    check_ok "Git user.email is set"
  else
    check_warn "Git user.email is not set (put it in ~/.gitconfig.local)"
  fi
}

# from_vim_conf DIR: true if DIR is a Git clone of vim-conf.
from_vim_conf() {
  case "$(git -C "$1" remote get-url origin 2>/dev/null || true)" in
    *vim-conf*) return 0 ;;
    *) return 1 ;;
  esac
}

check_vim_conf() {
  local vimrc_dir=""
  if [ -L "$HOME/.vimrc" ]; then
    vimrc_dir="$(cd "$(dirname "$HOME/.vimrc")" && cd "$(dirname "$(readlink "$HOME/.vimrc")")" 2>/dev/null && pwd -P)" || vimrc_dir=""
  fi
  if { [ -n "$vimrc_dir" ] && from_vim_conf "$vimrc_dir"; } || { [ -d "$HOME/.vim" ] && from_vim_conf "$HOME/.vim"; }; then
    check_warn "Vim config still comes from vim-conf (the Vim design will replace it)"
  else
    check_ok "Vim config does not come from vim-conf"
  fi
}

check_pwndbg() {
  local cmd missing=""
  for cmd in pwndbg $([ "$(dots_os)" = darwin ] && echo pwndbg-lldb); do
    has "$cmd" || missing="$missing $cmd"
  done
  if [ -z "$missing" ]; then
    check_ok "pwndbg is installed"
  else
    check_warn "pwndbg is not installed:$missing (optional: dots pwndbg)"
  fi
}

doctor_main() {
  check_links
  check_homebrew
  check_bundle
  check_tools
  check_llvm_path
  check_rust
  check_omz
  check_shell
  check_git_email
  check_vim_conf
  check_pwndbg
  [ "$DOCTOR_FAILS" -eq 0 ]
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  doctor_main
fi
