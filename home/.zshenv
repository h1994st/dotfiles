# Shared zsh environment for macOS and Linux.
# Every zsh reads this file: terminals, scripts, and `ssh host cmd`. So keep
# it to environment variables, and never print anything here.
# Put machine variables in ~/.zshenv.local (Git does not track it).

# Ubuntu: do not let /etc/zsh/zshrc run compinit. oh-my-zsh or ~/.zshrc runs
# it later, and the global run stops on the Homebrew folders.
skip_global_compinit=1

# Each folder only once in PATH and FPATH, so the file can run many times.
typeset -U path fpath

# _dots_path: put the tool folders in front of PATH. home/.zshrc runs it again
# on macOS, because /etc/zprofile (path_helper) moves the system folders in
# front for login shells.
_dots_path() {
  local brew_bin

  # macOS: /usr/local first, so that Homebrew (added next) comes before it.
  [[ $OSTYPE == darwin* ]] && path=(/usr/local/bin /usr/local/sbin $path)

  # Homebrew
  for brew_bin in /opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew /usr/local/bin/brew; do
    if [[ -x $brew_bin ]]; then
      eval "$("$brew_bin" shellenv)"
      path=("${brew_bin:h}" "${brew_bin:h:h}/sbin" $path)
      break
    fi
  done

  # LLVM from Homebrew: on PATH on Linux only. On macOS, keep the Apple clang.
  if [[ $OSTYPE == linux* && -n $HOMEBREW_PREFIX && -d $HOMEBREW_PREFIX/opt/llvm/bin ]]; then
    path=("$HOMEBREW_PREFIX/opt/llvm/bin" $path)
  fi

  # macOS: Homebrew Ruby before the system Ruby
  if [[ $OSTYPE == darwin* && -d /opt/homebrew/opt/ruby/bin ]]; then
    path=(/opt/homebrew/opt/ruby/bin $path)
  fi

  # Rust (rustup runs with --no-modify-path, so load cargo here)
  [[ -d $HOME/.cargo/bin ]] && path=("$HOME/.cargo/bin" $path)

  # bun
  [[ -d $HOME/.bun/bin ]] && path=("$HOME/.bun/bin" $path)

  # Scripts of the owner, for example dots
  path=("$HOME/.local/bin" $path)
}
_dots_path

export LC_CTYPE=en_US.UTF-8
export LC_ALL=en_US.UTF-8
export LANG=en_US.UTF-8
export EDITOR='vim'
# sudoedit opens Vim with the owner's vimrc, and makes no root-owned files.
export SUDO_EDITOR='vim'
export GOPATH=$HOME/GoWorkspace

if [[ -f $HOME/.zshenv.local ]]; then
  source "$HOME/.zshenv.local"
fi
