# zsh-users/zsh-autosuggestions
# Speed up pasting w/ autosuggest: https://github.com/zsh-users/zsh-autosuggestions/issues/238
pasteinit() {
  OLD_SELF_INSERT=${${(s.:.)widgets[self-insert]}[2,3]}
  zle -N self-insert url-quote-magic
}

pastefinish() {
  zle -N self-insert $OLD_SELF_INSERT
}

zstyle :bracketed-paste-magic paste-init pasteinit
zstyle :bracketed-paste-magic paste-finish pastefinish

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#b4befe,bold,underline"
bindkey '^ ' autosuggest-accept

# WSL-specific settings
if _is_wsl; then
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
    local target browser="$HOME/.scripts/wsl-browser"
    local name="${1:l}"
    [[ "$name" == file:/* ]] && name=${name%%[?#]*}
    if [[ "$name" == http://* || "$name" == https://* ||
          ( "$name" == *.(htm|html|xht|xhtml) && ! -d "$1" ) ]]; then
      if [[ -x "$browser" ]] && "$browser" --check; then
        "$browser" "$@"
        return
      fi
    fi

    if [[ $# -gt 0 && -e "$1" ]]; then
      target=$(wslpath -aw "${1:a}") || return 1
      shift
      /mnt/c/Windows/explorer.exe "$target" "$@"
    else
      /mnt/c/Windows/explorer.exe "$@"
    fi
  }
  alias cleanWSL='find . -name "*:Zone.Identifier" -type f -delete'
fi

# Aliases
_require_cmd eza    && alias ls='eza'
_require_cmd zellij && alias ze='zellij'
_require_cmd herdr  && alias h='herdr' he='herdr'
_require_cmd code   && alias c='code'

function zc() {
  _require_cmd zoxide || return 1
  z "$@" || return
  echo "Opening $(pwd -P)"
  code .
}
