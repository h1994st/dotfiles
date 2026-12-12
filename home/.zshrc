# Shared zsh settings for interactive shells, on macOS and Linux.
# The environment (PATH, Homebrew, locale, EDITOR) is in ~/.zshenv.
# Put machine settings for interactive shells in ~/.zshrc.local (Git does not
# track it).

# macOS login shells: /etc/zprofile (path_helper) ran after ~/.zshenv and put
# the system folders in front. Put the tool folders in front again.
if [[ $OSTYPE == darwin* && -o login ]] && (( $+functions[_dots_path] )); then
  _dots_path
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

# ---- Tool hooks --------------------------------------------------------------
# fnm adds a hook that runs on each cd, so it is for interactive shells only.
if (( $+commands[fnm] )); then
  eval "$(fnm env --use-on-cd --shell zsh)"
  eval "$(fnm completions --shell zsh)"
fi

# ---- Local settings ----------------------------------------------------------
if [[ -f $HOME/.zshrc.local ]]; then
  source "$HOME/.zshrc.local"
fi
