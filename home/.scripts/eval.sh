# FZF
export FZF_CTRL_T_OPTS="
  --walker-skip .git,node_modules,target
  --preview 'bat -n --color=always {}'
  --bind 'ctrl-/:change-preview-window(down|hidden|)'"
_require_cmd fzf && eval "$(fzf --zsh)"

# NVM
[[ -s "$HOMEBREW_PREFIX/opt/nvm/nvm.sh" ]] && source "$HOMEBREW_PREFIX/opt/nvm/nvm.sh"                                       # This loads nvm
[[ -s "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm" ]] && source "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm" # This loads nvm bash_completion

# PYENV
if [[ -d "$PYENV_ROOT/bin" ]]; then
  path=("$PYENV_ROOT/bin" "${path[@]}")
  eval "$(pyenv init - zsh)"
fi

# Zoxide
_require_cmd zoxide && eval "$(zoxide init zsh)"

# Atuin
_require_cmd atuin && eval "$(atuin init zsh)"
