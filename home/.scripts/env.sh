# Warn if a required command is missing. Returns 1 if missing so callers can short-circuit.
_require_cmd() { command -v "$1" &>/dev/null || { echo "warning: '$1' not found" >&2; return 1; }; }
_is_wsl() { grep -qi microsoft /proc/version 2>/dev/null; }

export LC_ALL=en_US.UTF-8
export LANG=en_US.UTF-8
export ZSH="$HOME/.oh-my-zsh"
export EDITOR="code"

export NVM_DIR="$HOME/.nvm"
export PYENV_ROOT="$HOME/.pyenv"

# Keep PATH and FPATH deduplicated across .zshrc reloads
typeset -gU path PATH fpath FPATH

# PATH
path+=(
  "$HOME/.yarn/bin"
  "$HOME/.cargo/bin"
  "$HOME/.local/bin"
  "/usr/local/opt/curl/bin"
)

# Check if running in WSL
if _is_wsl; then
  if [[ -x "$HOME/.scripts/wsl-browser" ]] && "$HOME/.scripts/wsl-browser" --check; then
    export BROWSER="$HOME/.scripts/wsl-browser"
  fi

  _win_user=$(cmd.exe /c "echo %USERNAME%" 2>/dev/null | tr -d '\r')
  _win_home="/mnt/c/Users/$_win_user"
  _win_dirs=(
    "/mnt/c/Program Files/Microsoft VS Code/bin"
    "$_win_home/AppData/Local/Programs/cursor/resources/app/bin"
    "/mnt/c/Program Files/WezTerm"
  )

  path+=("${_win_dirs[@]}" "/mnt/c/Windows")

  # Alias .exe programs so they can be run without the extension
  # Skips /mnt/c/Windows (too many system binaries) and names that shadow native commands
  for _win_dir in "${_win_dirs[@]}"; do
    for _exe in "$_win_dir"/*.exe(N); do
      _cmd="${${_exe##*/}%.exe}"
      (( $+commands[$_cmd] )) || alias "$_cmd"="'$_exe'"
    done
  done
  unset _win_user _win_home _win_dirs _win_dir _exe _cmd
fi

# Include env.secret.sh
[[ -f "$HOME/.scripts/env.secret.sh" ]] && source "$HOME/.scripts/env.secret.sh"

export PATH
