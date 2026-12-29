#!/usr/bin/env zsh

# ============================================
# CONFIGURATION
# ============================================

DOTFILES_DIR="${0:A:h}"

zmodload zsh/datetime 2>/dev/null || true

# APT packages to install on Linux
APT_PACKAGES=(
  "curl"      # HTTP client
  "gcc"       # C compiler
  "htop"      # interactive process viewer
  "iperf3"    # network bandwidth testing
  "lsof"      # list open files
  "progress"  # show progress of coreutils commands
  "rsync"     # file synchronization
  "unzip"     # archive extraction
  "vim"       # text editor
  "wget"      # file downloader
)

# Shared Homebrew packages for macOS and Linux
BREW_PACKAGES_COMMON=(
  "atuin"            # shell history manager
  "bat"              # cat clone with syntax highlighting
  "claude-code"      # Claude Code CLI
  "delta"            # git diff pager
  "eza"              # modern ls replacement
  "fd"               # fast find alternative
  "fzf"              # fuzzy finder
  "herdr"            # terminal agent multiplexer
  "hermes-agent"     # Hermes Agent CLI
  "jq"               # JSON processor
  "neovim"           # text editor
  "nvm"              # Node version manager
  "oven-sh/bun/bun"  # JavaScript runtime (brew tap oven-sh/bun)
  "pnpm"             # fast package manager
  "pyenv"            # Python version manager
  "ripgrep"          # fast grep alternative
  "rust"             # Rust toolchain
  "shfmt"            # shell script formatter
  "yarn"             # JavaScript package manager
  "zellij"           # terminal multiplexer
  "zoxide"           # smart directory jumper
)

# Homebrew packages to install on macOS
BREW_PACKAGES_MAC=(
  "${BREW_PACKAGES_COMMON[@]}"
  "docker"           # container runtime
  "docker-compose"   # multi-container orchestration
  "iperf3"           # network bandwidth testing
  "rsync"            # file synchronization
  "unzip"            # archive extraction
)

# Homebrew packages to install on Linux
BREW_PACKAGES_LINUX=(
  "${BREW_PACKAGES_COMMON[@]}"
)

# ============================================
# UI HELPERS
# ============================================

_init_ui() {
  if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
    _C_RESET=$'\033[0m'
    _C_BOLD=$'\033[1m'
    _C_DIM=$'\033[2m'
    _C_BLUE=$'\033[34m'
    _C_CYAN=$'\033[36m'
    _C_GREEN=$'\033[32m'
    _C_YELLOW=$'\033[33m'
    _C_RED=$'\033[31m'
  else
    _C_RESET=""
    _C_BOLD=""
    _C_DIM=""
    _C_BLUE=""
    _C_CYAN=""
    _C_GREEN=""
    _C_YELLOW=""
    _C_RED=""
  fi
}

_is_sourced() { [[ "${ZSH_EVAL_CONTEXT:-}" == *:file* ]]; }

_die() {
  if _is_sourced; then
    return 1
  fi
  exit 1
}

_platform_label() {
  if is_macos; then
    print -r -- "macOS"
  elif is_wsl; then
    print -r -- "WSL (Linux)"
  elif is_linux; then
    print -r -- "Linux"
  else
    print -r -- "${OSTYPE:-unknown}"
  fi
}

_banner() {
  local title="Dotfiles Installer"
  local display_dir="${DOTFILES_DIR/#$HOME/~}"
  local subtitle="$(_platform_label) · $display_dir"
  local -i width=44
  (( ${#title} > width )) && width=${#title}
  (( ${#subtitle} > width )) && width=${#subtitle}

  local -i inner=$(( width + 4 ))
  local rule="${(l:inner::─:)}"
  local title_pad="${(r:width:: :)title}"
  local sub_pad="${(r:width:: :)subtitle}"

  print -r -- ""
  print -r -- "${_C_BLUE}╭${rule}╮${_C_RESET}"
  print -r -- "${_C_BLUE}│${_C_RESET}  ${_C_BOLD}${title_pad}${_C_RESET}  ${_C_BLUE}│${_C_RESET}"
  print -r -- "${_C_BLUE}│${_C_RESET}  ${_C_DIM}${sub_pad}${_C_RESET}  ${_C_BLUE}│${_C_RESET}"
  print -r -- "${_C_BLUE}╰${rule}╯${_C_RESET}"
}

_section() { print -r -- ""; print -r -- "${_C_BLUE}◆${_C_RESET} ${_C_BOLD}$*${_C_RESET}"; }
_ok()      { print -r -- "${_C_DIM}│${_C_RESET}  ${_C_GREEN}✓${_C_RESET} $*"; }
_info()    { print -r -- "${_C_DIM}│${_C_RESET}  ${_C_CYAN}•${_C_RESET} $*"; }
_skip()    { print -r -- "${_C_DIM}│${_C_RESET}  ${_C_DIM}· $*${_C_RESET}"; }
_warn()    { print -r -- "${_C_DIM}│${_C_RESET}  ${_C_YELLOW}!${_C_RESET} $*"; }
_err()     { print -r -- "${_C_DIM}│${_C_RESET}  ${_C_RED}✗${_C_RESET} $*"; }
_sub()     { print -r -- "${_C_DIM}│    $*${_C_RESET}"; }
_kv()      { printf "%-18s %s" "$1" "$2"; }
_footer()  { print -r -- ""; print -r -- "${_C_GREEN}${_C_BOLD}✓ Done${_C_RESET} ${_C_DIM}in ${1}s${_C_RESET}"; print -r -- ""; }

# ============================================
# FUNCTIONS
# ============================================

is_macos() { [[ "$OSTYPE" == "darwin"* ]]; }
is_linux() { [[ "$OSTYPE" == "linux-gnu"* ]]; }
is_wsl() { grep -qi microsoft /proc/version 2>/dev/null; }

# Check if running in Zsh
check_zsh() {
  if [[ -z "${ZSH_VERSION:-}" ]]; then
    _err "Please switch to Zsh shell before running this script."
    _die
  fi
}

# Install oh-my-zsh if not present
install_oh_my_zsh() {
  if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    _section "Oh My Zsh"
    _info "Installing oh-my-zsh..."
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" &&
      _ok "oh-my-zsh installed" ||
      _warn "oh-my-zsh installation failed"
  fi
}

# Check all prerequisites and print actionable install guides if any are missing
check_prerequisites() {
  _section "Prerequisites"
  local -a missing=()
  local tool

  command -v git  &>/dev/null || missing+=("git")
  command -v curl &>/dev/null || missing+=("curl")
  command -v brew &>/dev/null || missing+=("brew")

  if [[ ${#missing[@]} -eq 0 ]]; then
    _ok "git, curl, brew ready"
    return
  fi

  for tool in "${missing[@]}"; do
    _err "Missing: $tool"
    case "$tool" in
      git)
        if is_macos; then
          _sub "Install: xcode-select --install"
          _sub "     or: brew install git"
        else
          _sub "Install: sudo apt-get install -y git"
        fi
        ;;
      curl)
        if is_macos; then
          _sub "Install: brew install curl"
        else
          _sub "Install: sudo apt-get install -y curl"
        fi
        ;;
      brew)
        _sub 'Install: /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
        _sub "Details: https://brew.sh"
        ;;
    esac
  done

  _warn "Install the above and re-run ./install.sh"
  _die
}

# Resolve a symlink target to an absolute path without requiring GNU realpath.
_resolve_symlink_target() {
  local link_path="$1"
  local link_target link_dir link_name

  link_target="$(readlink "$link_path")" || return 1
  if [[ "$link_target" != /* ]]; then
    link_target="$(dirname "$link_path")/$link_target"
  fi

  link_dir="$(cd "$(dirname "$link_target")" 2>/dev/null && pwd -P)" || return 1
  link_name="$(basename "$link_target")"
  printf "%s/%s\n" "$link_dir" "$link_name"
}

_replace_repo_symlinked_parent_dirs() {
  local rel_path="$1"
  local dotfiles_dir="$2"
  local rel_dir component current_path target_dir resolved_target
  local -i count=0

  REPLY=0
  rel_dir="$(dirname "$rel_path")"
  [[ "$rel_dir" == "." ]] && return

  current_path=""
  for component in ${(s:/:)rel_dir}; do
    current_path="${current_path:+$current_path/}$component"
    target_dir="$HOME/$current_path"

    if [[ ! -L "$target_dir" ]]; then
      continue
    fi

    resolved_target="$(_resolve_symlink_target "$target_dir" 2>/dev/null || true)"
    if [[ "$resolved_target" == "$dotfiles_dir/home" || "$resolved_target" == "$dotfiles_dir/home/"* ]]; then
      rm "$target_dir"
      mkdir -p "$target_dir"
      count=$((count + 1))
    fi
  done

  REPLY=$count
}

# Deploy dotfiles from home/ to $HOME as real files.
copy_dotfiles() {
  _section "Dotfiles"
  local dotfiles_dir backup_dir backed_up replaced_links replaced_dirs src_file rel_path target backup_path resolved_target
  dotfiles_dir="$DOTFILES_DIR"
  backup_dir="$HOME/.backup"
  backed_up=0
  replaced_links=0
  replaced_dirs=0

  while IFS= read -r -d '' src_file; do
    rel_path="${src_file#"$dotfiles_dir/home/"}"
    _replace_repo_symlinked_parent_dirs "$rel_path" "$dotfiles_dir"
    replaced_dirs=$((replaced_dirs + REPLY))

    target="$HOME/$rel_path"

    if [[ -L "$target" ]]; then
      resolved_target="$(_resolve_symlink_target "$target" 2>/dev/null || true)"
      if [[ "$resolved_target" == "$dotfiles_dir/home/"* ]]; then
        rm "$target"
        replaced_links=$((replaced_links + 1))
        continue
      fi
    fi

    if [[ -e "$target" || -L "$target" ]]; then
      backup_path="$backup_dir/$rel_path"
      mkdir -p "$(dirname "$backup_path")"
      cp -a "$target" "$backup_path"
      rm "$target"
      backed_up=$((backed_up + 1))
    fi
  done < <(find "$dotfiles_dir/home" -type f -print0)

  [[ $backed_up -gt 0 ]] && _info "Backed up $backed_up file(s) to ${backup_dir/#$HOME/~}"
  if [[ $replaced_dirs -eq 1 ]]; then
    _info "Replaced 1 repo symlinked directory with a real directory"
  elif [[ $replaced_dirs -gt 1 ]]; then
    _info "Replaced $replaced_dirs repo symlinked directories with real directories"
  fi
  [[ $replaced_links -gt 0 ]] && _info "Replaced $replaced_links repo symlink(s) with real files"

  rsync -a "$dotfiles_dir/home/" "$HOME/"
  _ok "Copied home/ → ~"
}

# Install APT packages on Linux
install_apt_packages() {
  is_linux || return

  _section "APT Packages"
  local -a packages=("${APT_PACKAGES[@]}")
  local -a packages_to_install=()
  local installed_apt package

  if is_wsl; then
    packages+=(xdg-utils)
    # WSL may map the Windows time zone to a legacy alias such as Asia/Saigon.
    if apt-cache policy tzdata-legacy | grep -Eq 'Candidate: [0-9]'; then
      packages+=(tzdata-legacy)
    fi
  fi

  installed_apt="$(dpkg-query -W -f='${Package}\t${Status}\n' 2>/dev/null)"
  for package in "${packages[@]}"; do
    grep -Fxq "${package}"$'\t'"install ok installed" <<<"$installed_apt" || packages_to_install+=("$package")
  done

  if [[ ${#packages_to_install[@]} -gt 0 ]]; then
    _info "Installing ${#packages_to_install[@]} package(s): ${packages_to_install[*]}"
    sudo apt-get update -qq && sudo apt-get install -y -qq "${packages_to_install[@]}" &&
      _ok "Installed ${#packages_to_install[@]} APT package(s)"
  else
    _ok "All ${#packages[@]} packages already installed"
  fi
}

# Install Homebrew packages
install_brew_packages() {
  _section "Brew Packages"
  local -a brew_packages=()
  local -a installed_formulas=()
  local -a packages_to_install=()
  local package

  if is_macos; then
    brew_packages=("${BREW_PACKAGES_MAC[@]}")
  elif is_linux; then
    brew_packages=("${BREW_PACKAGES_LINUX[@]}")
  fi

  installed_formulas=(${(f)"$(brew list --formula -1 2>/dev/null)"})
  for package in "${brew_packages[@]}"; do
    if (( ${installed_formulas[(Ie)$package]} )); then
      continue
    fi
    brew list "$package" &>/dev/null || packages_to_install+=("$package")
  done

  if [[ ${#packages_to_install[@]} -gt 0 ]]; then
    _info "Installing ${#packages_to_install[@]} package(s): ${packages_to_install[*]}"
    brew install "${packages_to_install[@]}" &&
      _ok "Installed ${#packages_to_install[@]} Homebrew package(s)"
  else
    _ok "All ${#brew_packages[@]} packages already installed"
  fi
}

_install_herdr_plugin() {
  local installed="$1"
  local display_name="$2"
  local match_pattern="$3"
  local repo="$4"
  local ref="${5:-}"
  local post_action="${6:-}"

  if grep -Fq "$match_pattern" <<<"$installed"; then
    _ok "$(_kv "$display_name" "${_C_DIM}already installed${_C_RESET}")"
    return
  fi

  local -a install_cmd=(herdr plugin install "$repo")
  [[ -n "$ref" ]] && install_cmd+=(--ref "$ref")
  install_cmd+=(--yes)

  _info "Installing $display_name..."
  "${install_cmd[@]}" || return
  if [[ -n "$post_action" ]]; then
    herdr plugin action invoke "$post_action" || return
  fi
  _ok "$(_kv "$display_name" "installed")"
}

# Install Herdr plugins
install_herdr_plugins() {
  _section "Herdr Plugins"
  if ! command -v herdr &>/dev/null; then
    _warn "herdr not found, skipping plugins"
    return
  fi

  local installed
  installed=$(herdr plugin list 2>/dev/null)

  _install_herdr_plugin "$installed" "herdr-keyhints"   "herdr-keyhints ("       "vuhuucuong/herdr-keyhints"
  _install_herdr_plugin "$installed" "herdr-bar"        "herdr-bar"              "jeffarese/herdr-bar"
  _install_herdr_plugin "$installed" "herdr-auto-title" "herdr.auto-title"       "kryptamine/herdr-auto-title" "stable"  "herdr.auto-title.restart"
  _install_herdr_plugin "$installed" "herdr-scope"      "kriuchkov.herdr-scope"  "kriuchkov/herdr-scope"       "release" "kriuchkov.herdr-scope.state-start"
}

# Herdr Bar detects fonts in WSL, but WezTerm renders on Windows.
install_herdr_windows_font() {
  local win_home="$1"
  local font_name="HerdrAgentIconsMax-Regular.ttf"
  local win_font_rel="AppData/Local/Microsoft/Windows/Fonts/$font_name"
  local -a fonts

  fonts=("${XDG_DATA_HOME:-$HOME/.local/share}"/fonts/HerdrAgentIconsMax*.ttf(Nom))
  if (( ! ${#fonts} )); then
    fonts=("${XDG_CONFIG_HOME:-$HOME/.config}"/herdr/plugins/github-installations/kriuchkov.herdr-scope-*/*/checkout/dist/"$font_name"(Nom))
  fi
  if (( ! ${#fonts} )); then
    _warn "Herdr Scope icon font not found, skipping Windows font install"
    return
  fi

  local target="$win_home/$win_font_rel"
  local font_dir="${target:h}"
  mkdir -p "$font_dir" &&
    { cmp -s "${fonts[1]}" "$target" || cp "${fonts[1]}" "$target"; } &&
    powershell.exe -NoProfile -NonInteractive -Command "
      \$ErrorActionPreference = 'Stop'
      \$file = Join-Path \$env:USERPROFILE '$win_font_rel'
      \$key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
      if (!(Test-Path \$key)) { New-Item -Path \$key -Force | Out-Null }
      New-ItemProperty -Path \$key -Name 'Herdr Agent Icons Max (TrueType)' -Value \$file -PropertyType String -Force | Out-Null
    " &&
    _ok "Installed Herdr Agent Icons Max for Windows" ||
    _err "Failed to install Herdr Agent Icons Max for Windows"
}

# Let Windows resolve each URL or file using its current associations.
configure_wsl_browser() {
  is_wsl || return

  _section "Default Browser (WSL)"
  local launcher="$HOME/.scripts/wsl-browser"
  local applications="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
  local desktop=wsl-browser.desktop mime
  local -a types=(x-scheme-handler/http x-scheme-handler/https text/html application/xhtml+xml)

  if [[ ! -x "$launcher" ]] || ! "$launcher" --check; then
    _warn "WSL browser launcher, powershell.exe or wslpath unavailable, skipping browser setup"
    return
  fi
  if ! command -v xdg-mime &>/dev/null; then
    _warn "xdg-mime not found, skipping browser setup"
    return
  fi

  if ! mkdir -p "$applications" || ! cat > "$applications/$desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Windows Default Browser
Exec=$launcher %U
Terminal=false
Categories=Network;WebBrowser;
MimeType=${(j:;:)types};
EOF
  then
    _warn "Could not register $desktop"
    return
  fi
  if ! xdg-mime default "$desktop" "${types[@]}"; then
    _warn "Could not set the WSL browser defaults"
    return
  fi
  for mime in "${types[@]}"; do
    if [[ "$(xdg-mime query default "$mime")" != "$desktop" ]]; then
      _warn "Could not verify $desktop for $mime, keeping the previous launcher"
      return
    fi
  done
  _ok "HTTP, HTTPS, HTML and XHTML now follow Windows defaults"
  rm -f "$applications/wsl-chrome.desktop" "$HOME/.scripts/wsl-chrome" ||
    _warn "Could not remove the old WSL Chrome launcher or desktop entry"
}

# Copy .wezterm.lua to Windows user profile (WSL only)
copy_wezterm_to_windows() {
  is_wsl || return

  _section "Windows Integration (WSL)"
  local win_home
  win_home=$(wslpath "$(cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')")

  if [[ -z "$win_home" || ! -d "$win_home" ]]; then
    _warn "Could not resolve Windows profile path, skipping WezTerm copy"
    return
  fi

  install_herdr_windows_font "$win_home"
  cp "$HOME/.wezterm.lua" "$win_home/.wezterm.lua" &&
    _ok ".wezterm.lua → $win_home" ||
    _err "Failed to copy .wezterm.lua to Windows profile"
}

# Reload active configs and restart into a fresh Zsh shell when interactive
reload_configs() {
  local start_time="${1:-$SECONDS}"
  local elapsed

  _section "Reload"

  if command -v herdr &>/dev/null; then
    if herdr status server 2>/dev/null | grep -q '^status: running'; then
      if herdr server reload-config &>/dev/null; then
        _ok "$(_kv "herdr" "config reloaded")"
      else
        _warn "$(_kv "herdr" "reload failed")"
      fi
    else
      _skip "$(_kv "herdr" "server not running")"
    fi
  fi

  if command -v tmux &>/dev/null && tmux info &>/dev/null; then
    if tmux source-file "$HOME/.tmux.conf" &>/dev/null; then
      _ok "$(_kv "tmux" "config reloaded")"
    else
      _warn "$(_kv "tmux" "reload failed")"
    fi
  fi

  if [[ -n "${EPOCHREALTIME:-}" ]]; then
    elapsed=$(printf "%.1f" $(( EPOCHREALTIME - start_time )))
  else
    elapsed="$(( SECONDS - ${start_time%.*} ))"
  fi

  if _is_sourced; then
    source "$HOME/.zshrc"
    _ok "$(_kv "zsh" "reloaded in current shell")"
    _footer "$elapsed"
  elif [[ -t 0 && -t 1 && -z "${DOTFILES_NO_EXEC:-}" ]]; then
    local target_zsh="zsh"
    [[ "${SHELL:-}" == */zsh && -x "$SHELL" ]] && target_zsh="$SHELL"
    _ok "$(_kv "zsh" "reloading shell (exec $target_zsh)")"
    _footer "$elapsed"
    exec "$target_zsh"
  else
    source "$HOME/.zshrc"
    _ok "$(_kv "zsh" "config validated")"
    _footer "$elapsed"
  fi
}

# Main execution
main() {
  local _install_start="${EPOCHREALTIME:-$SECONDS}"

  _init_ui
  check_zsh || return 1
  _banner
  check_prerequisites || return 1
  install_oh_my_zsh
  install_apt_packages
  install_brew_packages
  install_herdr_plugins
  copy_dotfiles
  configure_wsl_browser
  copy_wezterm_to_windows
  reload_configs "$_install_start"
}

main
