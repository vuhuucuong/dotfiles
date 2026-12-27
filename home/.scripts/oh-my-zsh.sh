ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

# Install missing zsh-users plugins and powerlevel10k theme without leaking loop vars
() {
  local -a plugin_repos=(
    "zsh-users/zsh-syntax-highlighting"
    "zsh-users/zsh-autosuggestions"
    "zsh-users/zsh-completions"
  )
  local repo plugin_name

  for repo in "${plugin_repos[@]}"; do
    plugin_name="${repo##*/}"
    if [[ ! -d "$ZSH_CUSTOM/plugins/$plugin_name" ]]; then
      git clone --depth=1 "https://github.com/$repo.git" "$ZSH_CUSTOM/plugins/$plugin_name"
    fi
  done

  if [[ ! -d "$ZSH_CUSTOM/themes/powerlevel10k" ]]; then
    git clone --depth=1 "https://github.com/romkatv/powerlevel10k.git" "$ZSH_CUSTOM/themes/powerlevel10k"
  fi
}

ZSH_THEME="powerlevel10k/powerlevel10k"
plugins=(
  git
  pip
  command-not-found
  vi-mode
  brew
  docker-compose
  docker
  fzf
  gem
  node
  nvm
  sudo
  yarn
  hermes
  man
  zsh-syntax-highlighting
  zsh-autosuggestions
  zsh-completions
)
source "$ZSH/oh-my-zsh.sh"
# Preload completion utility module so Tab completion doesn't fail lazily after a zsh upgrade
zmodload -i zsh/computil 2>/dev/null || true
