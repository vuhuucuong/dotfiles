#!/usr/bin/env zsh

# ============================================
# CONFIGURATION
# ============================================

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

# Homebrew packages to install on macOS
BREW_PACKAGES_MAC=(
  "antidote"         # zsh plugin manager
  "bat"              # cat clone with syntax highlighting
  "atuin"            # shell history manager
  "delta"            # git diff pager
  "docker"           # container runtime
  "docker-compose"   # multi-container orchestration
  "eza"            # modern ls replacement (Linux preferred)
  "fd"               # fast find alternative
  "furkankly/tap/zoetrope"  # agent session flow-graph viewer (brew tap furkankly/tap)
  "fzf"              # fuzzy finder
  "herdr"            # terminal agent multiplexer
  "iperf3"           # network bandwidth testing
  "jq"               # JSON processor
  "neovim"           # text editor
  "nvm"              # Node version manager
  "oven-sh/bun/bun"  # JavaScript runtime (brew tap oven-sh/bun)
  "pnpm"             # fast package manager
  "pyenv"            # Python version manager
  "ripgrep"          # fast grep alternative
  "rust"             # Rust toolchain
  "rsync"            # file synchronization
  "shfmt"            # shell script formatter
  "unzip"            # archive extraction
  "yarn"             # JavaScript package manager
  "zellij"         # terminal multiplexer (installed via binary on macOS)
  "zoxide"           # smart directory jumper
)

# Homebrew casks to install on macOS
BREW_CASKS_MAC=(
  "antigravity-cli"  # Google Antigravity CLI (agy)
)

# Homebrew packages to install on Linux
BREW_PACKAGES_LINUX=(
  "antidote"         # zsh plugin manager
  "bat"              # cat clone with syntax highlighting
  "atuin"            # shell history manager
  "delta"            # git diff pager
  "eza"              # modern ls replacement
  "fd"               # fast find alternative
  "furkankly/tap/zoetrope"  # agent session flow-graph viewer (brew tap furkankly/tap)
  "fzf"              # fuzzy finder
  "herdr"            # terminal agent multiplexer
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

# Binary URLs for macOS in format: "URL|BINARY_NAME"
BINARY_URLS_MAC=(
  # Add macOS binary URLs here
  # Example: "https://example.com/tool-mac|tool"
  "https://github.com/zellij-org/zellij/releases/download/v0.43.1/zellij-x86_64-apple-darwin.tar.gz|zellij"
  "https://github.com/sharkdp/bat/releases/download/v0.26.1/bat-v0.26.1-x86_64-apple-darwin.tar.gz|bat"
	"https://github.com/sharkdp/fd/releases/download/v10.0.0/fd-v10.0.0-x86_64-apple-darwin.tar.gz|fd"
	"https://github.com/mvdan/sh/releases/download/v3.13.1/shfmt_v3.13.1_darwin_amd64.tar.gz|shfmt"
)

# Binary URLs for Linux in format: "URL|BINARY_NAME"
BINARY_URLS_LINUX=(
  # Add Linux binary URLs here
  # Example: "https://example.com/tool-linux|tool"
)

# ============================================
# FUNCTIONS
# ============================================

_section() { printf "\n\033[1;34m┌─ %s\033[0m\n" "$*"; }

is_wsl() {
  grep -qi microsoft /proc/version 2>/dev/null
}

# Check if running in Zsh
check_zsh() {
  if [ -z "$ZSH_VERSION" ]; then
    echo "❌ Please switch to Zsh shell before running this script."
    exit 1
  fi
}

# Install oh-my-zsh if not present
install_oh_my_zsh() {
  if [ ! -d "$HOME/.oh-my-zsh" ]; then
    echo "🔧 oh-my-zsh not found. Installing oh-my-zsh..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
  fi
}

# Check all prerequisites and print actionable install guides if any are missing
check_prerequisites() {
  _section "Prerequisites"
  local missing=()

  command -v git  &>/dev/null || missing+=("git")
  command -v curl &>/dev/null || missing+=("curl")
  command -v brew &>/dev/null || missing+=("brew")

  if [ ${#missing[@]} -eq 0 ]; then
    echo "✅ All prerequisites met"
    return
  fi

  for tool in "${missing[@]}"; do
    echo ""
    echo "❌ Missing: $tool"
    case "$tool" in
      git)
        if [[ "$OSTYPE" == "darwin"* ]]; then
          echo "   Install: xcode-select --install"
          echo "       or: brew install git"
        else
          echo "   Install: sudo apt-get install -y git"
        fi
        ;;
      curl)
        if [[ "$OSTYPE" == "darwin"* ]]; then
          echo "   Install: brew install curl"
        else
          echo "   Install: sudo apt-get install -y curl"
        fi
        ;;
      brew)
        echo '   Install: /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
        echo "   Details: https://brew.sh"
        ;;
    esac
  done

  echo ""
  echo "Please install the above and re-run ./install.sh"
  exit 1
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
      replaced_dirs=$((replaced_dirs + 1))
    fi
  done
}

# Deploy dotfiles from home/ to $HOME as real files.
copy_dotfiles() {
  _section "Dotfiles"
  local dotfiles_dir backup_dir backed_up replaced_links replaced_dirs src_file rel_path target backup_path resolved_target
  dotfiles_dir="$(cd "$(dirname "$0")" && pwd)"
  backup_dir="$HOME/.backup"
  backed_up=0
  replaced_links=0
  replaced_dirs=0

  while IFS= read -r -d '' src_file; do
    rel_path="${src_file#"$dotfiles_dir/home/"}"
    _replace_repo_symlinked_parent_dirs "$rel_path" "$dotfiles_dir"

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

  [[ $backed_up -gt 0 ]] && echo "  Backed up $backed_up file(s) to $backup_dir"
  if [[ $replaced_dirs -eq 1 ]]; then
    echo "  Replaced 1 repo symlinked directory with a real directory"
  elif [[ $replaced_dirs -gt 1 ]]; then
    echo "  Replaced $replaced_dirs repo symlinked directories with real directories"
  fi
  [[ $replaced_links -gt 0 ]] && echo "  Replaced $replaced_links repo symlink(s) with real files"

  rsync -a "$dotfiles_dir/home/" "$HOME/"

  chmod +x "$HOME/.claude/statusline-command.sh" 2>/dev/null || true
  chmod +x "$HOME/.claude/fetch-usage.sh" 2>/dev/null || true
  chmod +x "$HOME/.gemini/antigravity-cli/statusline.sh" 2>/dev/null || true
  echo "✅ Dotfiles copied via rsync"
}

# Install APT packages on Linux
install_apt_packages() {
  if [[ "$OSTYPE" != "linux-gnu"* ]]; then
    return
  fi

  _section "APT Packages"
  local -a packages=("${APT_PACKAGES[@]}")
  # WSL may map the Windows time zone to a legacy alias such as Asia/Saigon.
  if is_wsl && apt-cache policy tzdata-legacy | grep -Eq 'Candidate: [0-9]'; then
    packages+=(tzdata-legacy)
  fi

  local APT_PACKAGES_TO_INSTALL=($(
    for package in "${packages[@]}"; do
      dpkg -l | grep -q "^ii  $package " || echo "$package"
    done
  ))

  if [ ${#APT_PACKAGES_TO_INSTALL[@]} -gt 0 ]; then
    echo "  Installing: ${APT_PACKAGES_TO_INSTALL[*]}"
    sudo apt-get update -qq && sudo apt-get install -y -qq "${APT_PACKAGES_TO_INSTALL[@]}"
    echo "✅ APT: installed ${APT_PACKAGES_TO_INSTALL[*]}"
  else
    echo "✅ APT: all packages already installed"
  fi
}

# Shared finalization: compare checksums, install, and clean up
_finalize_binary() {
  local source_path="$1" binary_name="$2"
  local binary_path="$HOME/.local/bin/$binary_name"
  local new_checksum
  new_checksum=$(shasum -a 256 "$source_path" | awk '{print $1}')

  if [ -f "$binary_path" ]; then
    local current_checksum
    current_checksum=$(shasum -a 256 "$binary_path" | awk '{print $1}')
    if [ "$current_checksum" = "$new_checksum" ]; then
      echo "  ✅ $binary_name up to date"
      return 0
    fi
  fi

  mv "$source_path" "$binary_path"
  chmod +x "$binary_path"
  echo "  ✅ $binary_name installed"
}

# Install binaries to ~/.local/bin
install_binaries() {
  _section "Binaries"
  local BINARY_URLS=()
  if [[ "$OSTYPE" == "darwin"* ]]; then
    BINARY_URLS=("${BINARY_URLS_MAC[@]}")
  elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    BINARY_URLS=("${BINARY_URLS_LINUX[@]}")
  fi

  mkdir -p "$HOME/.local/bin"

  if [ ${#BINARY_URLS[@]} -eq 0 ]; then
    echo "✅ Binaries: none configured"
    return
  fi

  for entry in "${BINARY_URLS[@]}"; do
    local url="${entry%%|*}"
    local binary_name="${entry##*|}"
    local temp_dir=$(mktemp -d)

    echo "  ⬇️  $binary_name..."
    if [[ "$url" == *.tar.gz ]]; then
      curl -fsSL "$url" -o "$temp_dir/archive.tar.gz" || { echo "  ❌ Failed to download $binary_name"; rm -rf "$temp_dir"; continue; }
      tar -xzf "$temp_dir/archive.tar.gz" -C "$temp_dir"
      local extracted=$(find "$temp_dir" -name "$binary_name" -type f | head -n 1)
      [ -z "$extracted" ] && { echo "  ❌ Could not find $binary_name in archive"; rm -rf "$temp_dir"; continue; }
      _finalize_binary "$extracted" "$binary_name"
    else
      curl -fsSL "$url" -o "$temp_dir/$binary_name" || { echo "  ❌ Failed to download $binary_name"; rm -rf "$temp_dir"; continue; }
      _finalize_binary "$temp_dir/$binary_name" "$binary_name"
    fi
    rm -rf "$temp_dir"
  done
  echo "✅ Binaries done"
}

# Install Homebrew packages
install_brew_packages() {
  _section "Brew Packages"
  local BREW_PACKAGES=()
  if [[ "$OSTYPE" == "darwin"* ]]; then
    BREW_PACKAGES=("${BREW_PACKAGES_MAC[@]}")
  elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    BREW_PACKAGES=("${BREW_PACKAGES_LINUX[@]}")
  fi

  local PACKAGES_TO_INSTALL=($(
    for package in "${BREW_PACKAGES[@]}"; do
      brew list "$package" &>/dev/null || echo "$package"
    done
  ))

  if [ ${#PACKAGES_TO_INSTALL[@]} -gt 0 ]; then
    echo "  Installing: ${PACKAGES_TO_INSTALL[*]}"
    brew install "${PACKAGES_TO_INSTALL[@]}"
    echo "✅ Brew: installed ${PACKAGES_TO_INSTALL[*]}"
  else
    echo "✅ Brew: all packages already installed"
  fi

  if [[ "$OSTYPE" == "darwin"* ]] && [ ${#BREW_CASKS_MAC[@]} -gt 0 ]; then
    local CASKS_TO_INSTALL=($(
      for cask in "${BREW_CASKS_MAC[@]}"; do
        brew list --cask "$cask" &>/dev/null || echo "$cask"
      done
    ))

    if [ ${#CASKS_TO_INSTALL[@]} -gt 0 ]; then
      echo "  Installing casks: ${CASKS_TO_INSTALL[*]}"
      brew install --cask "${CASKS_TO_INSTALL[@]}"
      echo "✅ Brew Casks: installed ${CASKS_TO_INSTALL[*]}"
    else
      echo "✅ Brew Casks: all casks already installed"
    fi
  fi
}

# Install Antigravity CLI on Linux (macOS uses the Homebrew cask above)
install_antigravity_cli_linux() {
  if [[ "$OSTYPE" != "linux-gnu"* ]]; then
    return
  fi

  _section "Antigravity CLI"
  if command -v agy &>/dev/null; then
    echo "✅ Antigravity CLI (agy): already installed"
    return
  fi

  echo "  Installing Antigravity CLI..."
  if curl -fsSL https://antigravity.google/cli/install.sh | bash; then
    echo "✅ Antigravity CLI (agy): installed"
  else
    echo "❌ Failed to install Antigravity CLI"
  fi
}

# Install Herdr plugins
install_herdr_plugins() {
  _section "Herdr Plugins"
  if ! command -v herdr &>/dev/null; then
    echo "⚠️  herdr not found, skipping plugins"
    return
  fi
  local installed
  installed=$(herdr plugin list 2>/dev/null)

  # zoetrope needs the agent integrations to learn session ids.
  herdr integration install claude &>/dev/null || true
  herdr integration install codex &>/dev/null || true
  herdr integration install antigravity-cli &>/dev/null || true

  if grep -Fq "herdr-keyhints (" <<<"$installed"; then
    echo "✅ Herdr plugin herdr-keyhints: already installed"
  else
    herdr plugin install vuhuucuong/herdr-keyhints --yes && echo "✅ Herdr plugin: installed herdr-keyhints"
  fi

  if grep -q "herdr-bar" <<<"$installed"; then
    echo "✅ Herdr plugin herdr-bar: already installed"
  else
    herdr plugin install jeffarese/herdr-bar --yes && echo "✅ Herdr plugin: installed herdr-bar"
  fi

  if grep -q "herdr.auto-title" <<<"$installed"; then
    echo "✅ Herdr plugin herdr-auto-title: already installed"
  else
    herdr plugin install kryptamine/herdr-auto-title --ref stable --yes &&
      herdr plugin action invoke herdr.auto-title.restart &&
      echo "✅ Herdr plugin: installed herdr-auto-title"
  fi

  if grep -Fq "kriuchkov.herdr-scope" <<<"$installed"; then
    echo "✅ Herdr plugin herdr-scope: already installed"
  else
    herdr plugin install kriuchkov/herdr-scope --ref release --yes &&
      herdr plugin action invoke kriuchkov.herdr-scope.state-start &&
      echo "✅ Herdr plugin: installed herdr-scope"
  fi

  if grep -q "furkankly.zoetrope" <<<"$installed"; then
    echo "✅ Herdr plugin zoetrope: already installed"
  else
    herdr plugin install furkankly/zoetrope/herdr-plugin --yes &&
      herdr plugin action invoke setup-keys --plugin furkankly.zoetrope &&
      echo "✅ Herdr plugin: installed zoetrope"
  fi
}

# Herdr Bar detects fonts in WSL, but WezTerm renders on Windows.
install_herdr_windows_font() {
  local -a fonts
  fonts=("${XDG_DATA_HOME:-$HOME/.local/share}"/fonts/HerdrAgentIconsMax*.ttf(Nom))
  if (( ! ${#fonts} )); then
    fonts=("${XDG_CONFIG_HOME:-$HOME/.config}"/herdr/plugins/github-installations/kriuchkov.herdr-scope-*/*/checkout/dist/HerdrAgentIconsMax-Regular.ttf(Nom))
  fi
  if (( ! ${#fonts} )); then
    echo "⚠️  Herdr Scope icon font not found, skipping Windows font install"
    return
  fi

  local font_dir="$1/AppData/Local/Microsoft/Windows/Fonts"
  local target="$font_dir/HerdrAgentIconsMax-Regular.ttf"
  mkdir -p "$font_dir" &&
    { cmp -s "${fonts[1]}" "$target" || cp "${fonts[1]}" "$target"; } &&
    powershell.exe -NoProfile -NonInteractive -Command '
      $ErrorActionPreference = "Stop"
      $file = Join-Path $env:USERPROFILE "AppData/Local/Microsoft/Windows/Fonts/HerdrAgentIconsMax-Regular.ttf"
      $key = "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts"
      if (!(Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
      New-ItemProperty -Path $key -Name "Herdr Agent Icons Max (TrueType)" -Value $file -PropertyType String -Force | Out-Null
    ' &&
    echo "✅ Installed Herdr Agent Icons Max for Windows" ||
    echo "❌ Failed to install Herdr Agent Icons Max for Windows"
}

# Copy .wezterm.lua to Windows user profile (WSL only)
copy_wezterm_to_windows() {
  if ! is_wsl; then
    return
  fi

  local win_home
  win_home=$(wslpath "$(cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')")

  if [ -z "$win_home" ] || [ ! -d "$win_home" ]; then
    echo "⚠️  Could not resolve Windows profile path, skipping WezTerm copy"
    return
  fi

  install_herdr_windows_font "$win_home"
  cp "$HOME/.wezterm.lua" "$win_home/.wezterm.lua" &&
    echo "✅ .wezterm.lua → $win_home" ||
    echo "❌ Failed to copy .wezterm.lua to Windows profile"
}

# Configure Antigravity CLI settings without clobbering runtime keys (trustedWorkspaces, permissions, etc.)
configure_antigravity_cli() {
  _section "Antigravity CLI Settings"
  if ! command -v jq &>/dev/null; then
    echo "⚠️  jq not found, skipping Antigravity CLI settings merge"
    return
  fi

  local settings_dir="$HOME/.gemini/antigravity-cli"
  local settings_file="$settings_dir/settings.json"
  mkdir -p "$settings_dir"

  local tmp_file
  tmp_file=$(mktemp)

  local jq_filter='.usageIndicators = [] | .statusLine = {type: "command", command: "~/.gemini/antigravity-cli/statusline.sh", stack_with_default: false}'

  if [ -f "$settings_file" ] && jq empty "$settings_file" &>/dev/null; then
    jq "$jq_filter" "$settings_file" > "$tmp_file"
  else
    jq -n "$jq_filter" > "$tmp_file"
  fi

  mv "$tmp_file" "$settings_file"
  echo "✅ Antigravity CLI: configured compact single-line statusLine"
}

# Configure Claude Code settings without clobbering runtime keys (permissions, plugins, Herdr/Orca hooks, etc.)
configure_claude_cli() {
  _section "Claude Code Settings"
  if ! command -v jq &>/dev/null; then
    echo "⚠️  jq not found, skipping Claude Code settings merge"
    return
  fi

  local settings_dir="$HOME/.claude"
  local settings_file="$settings_dir/settings.json"
  mkdir -p "$settings_dir"

  local tmp_file
  tmp_file=$(mktemp)

  local jq_filter='
    def ensure_fetch_hook($event):
      .hooks = (.hooks // {})
      | .hooks[$event] = (.hooks[$event] // [])
      | if ([.hooks[$event][]?.hooks[]?.command // empty | select(contains("fetch-usage.sh"))] | length) == 0 then
          .hooks[$event] += [{
            matcher: "",
            hooks: [{
              type: "command",
              command: "bash ~/.claude/fetch-usage.sh > /dev/null 2>&1 &"
            }]
          }]
        else
          .
        end;
    .statusLine = {type: "command", command: "bash ~/.claude/statusline-command.sh"}
    | ensure_fetch_hook("PreToolUse")
    | ensure_fetch_hook("Stop")
  '

  if [ -f "$settings_file" ] && jq empty "$settings_file" &>/dev/null; then
    jq "$jq_filter" "$settings_file" > "$tmp_file"
  else
    jq -n "$jq_filter" > "$tmp_file"
  fi

  mv "$tmp_file" "$settings_file"
  echo "✅ Claude Code: configured compact single-line statusLine and usage hooks"
}

# Source the updated .zshrc
reload_zshrc() {
  source "$HOME/.zshrc"
  echo "🎉 Done!"
}

# Main execution
main() {
  check_zsh
  check_prerequisites
  install_oh_my_zsh
  install_apt_packages
  install_brew_packages
  install_antigravity_cli_linux
  install_herdr_plugins
  install_binaries
  copy_dotfiles
  configure_antigravity_cli
  configure_claude_cli
  copy_wezterm_to_windows
  reload_zshrc
}

main
