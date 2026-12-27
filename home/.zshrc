# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# load ENV & path
source "$HOME/.scripts/env.sh"
# Load Homebrew environment
if [[ "$OSTYPE" == "linux-gnu"* && -x /home/linuxbrew/.linuxbrew/bin/brew ]]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
  typeset +x FPATH
elif [[ "$OSTYPE" == "darwin"* && -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
  typeset +x FPATH
fi

source "$HOME/.scripts/oh-my-zsh.sh"
# load app eval
source "$HOME/.scripts/eval.sh"
# load keybindings
source "$HOME/.scripts/keybindings.sh"

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f "$HOME/.p10k.zsh" ]] || source "$HOME/.p10k.zsh"
