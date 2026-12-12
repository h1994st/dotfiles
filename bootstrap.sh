#!/usr/bin/env bash
# bootstrap.sh [-n]: set up a new machine from a clone of this repository.
# It must work with bash 3.2 (the bash of macOS) and only the OS tools.
# Each step skips work that is already done, so you can run it again.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/scripts/lib.sh"

dots_parse_flags "$@"
dots_no_args "bootstrap.sh"
dots="$DOTS_REPO/home/.local/bin/dots"
dry_flag=()
[ "$DOTS_DRY_RUN" = 1 ] && dry_flag=(-n)

step() { dots_log step "$*"; }

# 1. Linux: the packages that Homebrew needs, and zsh.
if [ "$(dots_os)" = linux ]; then
  step "install the Homebrew requirements and zsh with apt-get"
  dots_run sudo apt-get update
  dots_run sudo apt-get install -y build-essential procps curl file git zsh
fi

# 2. Homebrew
step "Homebrew"
# DOTS_BREW_PATHS: where Homebrew can be. Tests change it.
brew_paths="${DOTS_BREW_PATHS:-/opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew /usr/local/bin/brew}"

find_brew() {
  local candidate
  command -v brew 2>/dev/null && return 0
  for candidate in $brew_paths; do
    if [ -x "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 0
}

brew_bin="$(find_brew)"
if [ -n "$brew_bin" ]; then
  dots_log brew "already installed"
else
  # The installer runs without prompts, so it cannot ask for the sudo
  # password. Ask for it first.
  dots_run sudo -v
  # shellcheck disable=SC2016 # the inner shell expands it, not this one
  dots_run bash -c 'NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
  brew_bin="$(find_brew)"
fi
if [ -n "$brew_bin" ]; then
  eval "$("$brew_bin" shellenv)"
  # Linux: Homebrew llvm on PATH, as home/.zshrc does.
  if [ "$(dots_os)" = linux ]; then
    llvm_prefix="$("$brew_bin" --prefix llvm 2>/dev/null || true)"
    if [ -n "$llvm_prefix" ] && [ -d "$llvm_prefix/bin" ]; then
      PATH="$llvm_prefix/bin:$PATH"
    fi
  fi
fi

# 3. Homebrew packages
step "Homebrew packages"
"$dots" brew ${dry_flag[@]+"${dry_flag[@]}"}

# 4. oh-my-zsh (it must not write ~/.zshrc)
step "oh-my-zsh"
if [ -d "$HOME/.oh-my-zsh" ]; then
  dots_log omz "already installed"
else
  # shellcheck disable=SC2016 # the inner shell expands it, not this one
  dots_run bash -c 'sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended --keep-zshrc'
fi

# 5. Rust
step "rustup"
"$dots" rustup ${dry_flag[@]+"${dry_flag[@]}"}
# The installer does not change PATH (--no-modify-path); load cargo here, as
# home/.zshenv does, so that the doctor step finds it.
if [ -f "$HOME/.cargo/env" ]; then
  # shellcheck source=/dev/null
  . "$HOME/.cargo/env"
fi

# 6. Symlinks
step "link"
"$dots" link ${dry_flag[@]+"${dry_flag[@]}"}

step "vim"
"$dots" vim ${dry_flag[@]+"${dry_flag[@]}"} ||
  dots_log vim "some plugins failed; run dots vim again later"

# 7. Login shell: print the command; do not run chsh.
step "login shell"
case "${SHELL:-}" in
  */zsh) dots_log shell "zsh" ;;
  *) dots_log shell "not zsh; to change it, run: chsh -s \"\$(command -v zsh)\"" ;;
esac

# 8. Doctor
step "doctor"
if [ "$DOTS_DRY_RUN" = 1 ]; then
  dots_log would "dots doctor"
else
  "$dots" doctor
fi
