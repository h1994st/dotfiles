# Shared zsh settings for macOS and Linux.
# Put machine settings in ~/.zshrc.local (Git does not track it).

# ---- Homebrew ----------------------------------------------------------------
# macOS: /usr/local first, so that Homebrew (added next) comes before it.
if [[ $OSTYPE == darwin* ]]; then
  export PATH="/usr/local/bin:/usr/local/sbin:$PATH"
fi

for brew_bin in /opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew /usr/local/bin/brew; do
  if [[ -x $brew_bin ]]; then
    eval "$("$brew_bin" shellenv)"
    break
  fi
done
unset brew_bin

# LLVM from Homebrew: on PATH on Linux only. On macOS, keep the Apple clang.
if [[ $OSTYPE == linux* ]] && (( $+commands[brew] )); then
  llvm_prefix="$(brew --prefix llvm 2>/dev/null)"
  [[ -d $llvm_prefix/bin ]] && export PATH="$llvm_prefix/bin:$PATH"
  unset llvm_prefix
fi

# ---- oh-my-zsh ---------------------------------------------------------------
ZSH=$HOME/.oh-my-zsh
ZSH_THEME="dallas"
plugins=(git sublime vscode brew)
if [[ -f $ZSH/oh-my-zsh.sh ]]; then
  source "$ZSH/oh-my-zsh.sh"
else
  # oh-my-zsh starts the completion system. Without it, start it here, so the
  # tool completions below work.
  autoload -Uz compinit bashcompinit && compinit -u && bashcompinit
fi

# ---- Aliases -----------------------------------------------------------------
alias zshconfig="vim ~/.zshrc"
alias applyzshconfig="source ~/.zshrc"
alias gotoprojects="cd ~/Developer/Project"
alias vimconfig="vim ~/.vimrc"

# ---- Environment -------------------------------------------------------------
export LC_CTYPE=en_US.UTF-8
export LC_ALL=en_US.UTF-8
export LANG=en_US.UTF-8
export EDITOR='vim'

# Go
export GOPATH=$HOME/GoWorkspace

# macOS only: Homebrew Ruby before the system Ruby
if [[ $OSTYPE == darwin* ]] && [[ -d /opt/homebrew/opt/ruby/bin ]]; then
  export PATH="/opt/homebrew/opt/ruby/bin:$PATH"
fi

# bun
[[ -d $HOME/.bun/bin ]] && export PATH="$HOME/.bun/bin:$PATH"

# Scripts of the owner, for example dots
export PATH="$HOME/.local/bin:$PATH"

# ---- Tool hooks --------------------------------------------------------------
if (( $+commands[fnm] )); then
  eval "$(fnm env --use-on-cd --shell zsh)"
  eval "$(fnm completions --shell zsh)"
fi

# ---- Local settings ----------------------------------------------------------
if [[ -f $HOME/.zshrc.local ]]; then
  source "$HOME/.zshrc.local"
fi
