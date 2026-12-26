# WSL-specific settings
if grep -q microsoft /proc/version 2>/dev/null; then
  # Convert Windows paths (C:\foo) to WSL paths (/mnt/c/foo) on paste/drag-drop
  _wsl_paste_convert() {
    local before_len=${#LBUFFER}
    zle .$WIDGET
    local pasted="${LBUFFER:$before_len}"
    if [[ "$pasted" == *\\* ]]; then
      pasted="$(printf '%s' "$pasted" | sed 's|\\|/|g; s|\([A-Za-z]\):/|/mnt/\L\1/|g')"
      LBUFFER="${LBUFFER:0:$before_len}${pasted}"
    fi
  }
  zle -N bracketed-paste _wsl_paste_convert

  unalias open 2>/dev/null || true
  function open {
    local target
    if [[ -e "$1" ]]; then
      target=$(wslpath -aw "${1:a}") || return 1
      shift
      /mnt/c/Windows/explorer.exe "$target" "$@"
    else
      /mnt/c/Windows/explorer.exe "$@"
    fi
  }
  alias cleanWSL='find . -name "*:Zone.Identifier" -type f -delete'
fi

# aliases
_require_cmd eza     && alias ls='eza'
_require_cmd zellij  && alias ze='zellij'
_require_cmd herdr   && alias h='herdr' he='herdr'
_require_cmd code    && alias c='code'

function zc() {
  _require_cmd zoxide || return 1
  z "$@"
  echo "Opening $(pwd -P)"
  code .
}

# Preview file content using bat (https://github.com/sharkdp/bat)
export FZF_CTRL_T_OPTS="
  --walker-skip .git,node_modules,target
  --preview 'bat -n --color=always {}'
  --bind 'ctrl-/:change-preview-window(down|hidden|)'"
