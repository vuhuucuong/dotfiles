# AGENTS.md

This file provides guidance to AI coding agents when working with code in this repository.

## Overview

Personal dotfiles for macOS, Linux, and WSL. All configuration files live under `home/` and are copied to `$HOME` via `rsync` when `install.sh` runs.

## Installation

```bash
./install.sh   # Deploys home/ to $HOME, installs packages, reloads .zshrc
```

The script must be run with Zsh. Prerequisites: Zsh, Homebrew, and oh-my-zsh (auto-installed if missing).

To re-deploy dotfiles only (without reinstalling packages):
```bash
rsync -a home/ "$HOME/"
```

On WSL, `.wezterm.lua` is also copied to the Windows user profile (`%USERPROFILE%`).

## Repository Structure

```
home/                              # Mirrors $HOME
  .zshrc                           # Entry point: sources all .scripts/
  .scripts/
    env.sh                         # Helpers, exports, PATH setup, WSL aliases
    eval.sh                        # Tool inits: fzf, nvm, pyenv, zoxide, atuin
    keybindings.sh                 # ZSH keybindings, autosuggest, paste, aliases
    oh-my-zsh.sh                   # oh-my-zsh plugin/theme cloning and loading
    wsl-browser                    # Opens WSL paths and URLs with Windows defaults
    env.secret.sh                  # (not committed) private env vars
  .p10k.zsh                        # Powerlevel10k prompt config (Pure style)
  .config/nvim/
    init.lua                       # Bootstraps lazy.nvim, sets leader keys
    lua/plugins.lua                # Plugins: nvim-surround
  .config/zellij/
    config.kdl                     # Zellij config with vim-style keybindings
    themes/catppuccin.kdl          # Catppuccin theme variants (latte/frappe/macchiato/mocha)
  .config/alacritty/
    alacritty.toml                 # Alacritty terminal config
  .config/herdr/
    config.toml                    # Herdr config: catppuccin-mocha, vim keys, herdr-bar
  .wezterm.lua                     # WezTerm config (Catppuccin Mocha, Maple Mono NF)
  .gitconfig                       # delta pager, rebase-on-pull, VS Code diff/merge
  .gitignore                       # Global git ignores (macOS, Neovim)
  .editorconfig                    # Code style: LF, UTF-8, 2-space indent
  .tmux.conf                       # Tmux config with Catppuccin theme
  .docker/config.json              # Docker CLI plugins path
install.sh                         # Bootstrap script
AGENTS.md                          # This file — AI agent guidance
README.md                          # Installation and setup guide
```

## Key Conventions

- **Adding a new dotfile**: Place it under `home/` mirroring its `$HOME` path. It will be deployed by the next `install.sh` run or manual `rsync`.
- **Adding packages**: Edit the appropriate array in `install.sh` (`APT_PACKAGES`, `BREW_PACKAGES_COMMON`, `BREW_PACKAGES_LINUX`, or `BREW_PACKAGES_MAC`).
- **Shell customization**: Aliases, functions, autosuggest, and keybindings go in `.scripts/keybindings.sh`; helpers, env vars, and PATH in `.scripts/env.sh`; tool `eval` initializations in `.scripts/eval.sh`.
- **Secrets**: Place private env vars in `~/.scripts/env.secret.sh` (not tracked in git, sourced last by `env.sh`).
- **WSL-specific logic**: Gated by `is_wsl` in `install.sh` and `_is_wsl` (defined in `env.sh`) in shell scripts, both checking `grep -qi microsoft /proc/version 2>/dev/null`.
- Agent settings, status scripts and integration hooks live in `~/code/agents`. Use its `./install.sh --configs` to deploy them.

## Workflow Rules

- **After editing any file under `home/` or `install.sh`**: Always ask the user if they want to run `./install.sh` to deploy the changes.

---

## Detailed File Reference

### `install.sh`

Bootstrap script. Key sections:

- Verifies shell is Zsh
- Auto-installs oh-my-zsh if missing
- Backs up existing dotfiles and copies `home/` into `$HOME` using rsync.
- On WSL, `configure_wsl_browser` registers a per-user `wsl-browser.desktop` entry in the XDG applications directory and sets HTTP, HTTPS, HTML and XHTML defaults with `xdg-mime`. Verify all four associations before removing the old Chrome launcher and desktop entry.
- On WSL: copies `.wezterm.lua` to Windows user profile via `wslpath`

**Package arrays:**

| Variable | Contents |
|---|---|
| `APT_PACKAGES` | curl, gcc, htop, iperf3, lsof, progress, rsync, unzip, vim, wget (WSL adds `xdg-utils` and, when available, `tzdata-legacy`) |
| `BREW_PACKAGES_COMMON` | atuin, bat, claude-code, delta, eza, fd, fzf, herdr, hermes-agent, jq, neovim, nvm, oven-sh/bun/bun, pnpm, pyenv, ripgrep, rust, shfmt, yarn, zellij, zoxide |
| `BREW_PACKAGES_MAC` | `BREW_PACKAGES_COMMON` + docker, docker-compose, iperf3, rsync, unzip |
| `BREW_PACKAGES_LINUX` | `BREW_PACKAGES_COMMON` |

**Helper functions:** `_init_ui`, `_is_sourced`, `_die`, `_platform_label`, `_banner`, `_section`, `_ok`, `_info`, `_skip`, `_warn`, `_err`, `_sub`, `_kv`, `_footer`, `is_macos`, `is_linux`, `is_wsl`, `check_zsh`, `check_prerequisites`, `install_oh_my_zsh`, `_resolve_symlink_target`, `_replace_repo_symlinked_parent_dirs`, `copy_dotfiles`, `install_apt_packages`, `install_brew_packages`, `_install_herdr_plugin`, `install_herdr_plugins`, `install_herdr_windows_font`, `configure_wsl_browser`, `copy_wezterm_to_windows`, `reload_configs`

**Post-install reload:** `reload_configs` reloads running Herdr/Tmux servers, then sources `~/.zshrc` (when sourced or non-interactive) or replaces the installer process via `exec "$SHELL"` when `$SHELL` is an executable `zsh`, falling back to `exec zsh` (when executed interactively; set `DOTFILES_NO_EXEC=1` to skip `exec`).

---

### `.zshrc`

Load order:
1. Powerlevel10k instant prompt
2. `~/.scripts/env.sh`
3. Homebrew shellenv (Linux: `/home/linuxbrew/...`, macOS: `/opt/homebrew/bin/brew`), then unexports `FPATH` (`typeset +x FPATH`)
4. `~/.scripts/oh-my-zsh.sh`
5. `~/.scripts/eval.sh`
6. `~/.scripts/keybindings.sh`
7. `~/.p10k.zsh`

---

### `.scripts/env.sh`

**Exports:** `LC_ALL`, `LANG` (en_US.UTF-8), `ZSH`, `EDITOR=code`, `NVM_DIR`, `PYENV_ROOT`

**PATH & FPATH deduplication (`typeset -gU path PATH fpath FPATH`):** adds `~/.yarn/bin`, `~/.cargo/bin`, `~/.local/bin`, `/usr/local/opt/curl/bin`

**WSL block** (detected via `_is_wsl`):
- Exports `BROWSER=$HOME/.scripts/wsl-browser` when `--check` finds `powershell.exe` and `wslpath`. The launcher converts local paths and file URIs with `wslpath` and passes targets via `WSLENV` to PowerShell `Start-Process`.
- Extracts Windows username via `cmd.exe /c "echo %USERNAME%"`
- Adds to PATH: VS Code, Cursor, WezTerm, `/mnt/c/Windows`
- Creates `.exe` aliases for Windows binaries from those app dirs (excludes `/mnt/c/Windows` and names that shadow native commands)
- Unsets temporary `_win_*`, `_exe`, and `_cmd` variables

Sources `~/.scripts/env.secret.sh` if present.

**Helpers:**
- `_require_cmd` — returns 1 if a command is not found, used to guard conditional aliases/inits
- `_is_wsl` — checks `grep -qi microsoft /proc/version 2>/dev/null`

---

### `.scripts/eval.sh`

Conditionally initializes:
- **fzf** — sets `FZF_CTRL_T_OPTS` and runs `eval "$(fzf --zsh)"` (guarded by `_require_cmd`)
- **NVM** — from `$HOMEBREW_PREFIX/opt/nvm`
- **Pyenv** — prepends `$PYENV_ROOT/bin` and runs `eval "$(pyenv init - zsh)"`
- **Zoxide** — `zoxide init zsh` (guarded by `_require_cmd`)
- **Atuin** — `atuin init zsh` (guarded by `_require_cmd`)

---

### `.scripts/keybindings.sh`

**Paste handling:**
- Overrides `zsh-autosuggestions` paste behavior (`pasteinit`/`pastefinish`) to avoid lag
- WSL (via `_is_wsl`): converts pasted Windows paths (`C:\foo\bar` → `/mnt/c/foo/bar`) via `sed`

**Autosuggest style:** `fg=#b4befe,bold,underline` (Catppuccin Lavender)

**Keybindings:**
- `Ctrl+Space` — accept autosuggest

**Aliases (guarded by `_require_cmd`):**
- `ls` → `eza`
- `ze` → `zellij`
- `h`, `he` → `herdr`
- `c` → `code`
- `cleanWSL` — delete `*:Zone.Identifier` files (WSL only)

**Functions:**
- `open [path|URL]` — opens HTTP(S) and HTML/XHTML with their current Windows defaults. Other targets use Explorer (WSL only).
- `zc [dir]` — zoxide jump (`z "$@" || return`) then `code .`

---

### `.scripts/oh-my-zsh.sh`

Auto-installs missing plugins and theme via shallow git clone (`--depth=1`) inside an anonymous function (no leaked loop vars) into `$ZSH_CUSTOM`:
- `zsh-users/zsh-syntax-highlighting`
- `zsh-users/zsh-autosuggestions`
- `zsh-users/zsh-completions`
- `romkatv/powerlevel10k` (theme)

**Plugins enabled (18):** git, pip, command-not-found, vi-mode, brew, docker-compose, docker, fzf, gem, node, nvm, sudo, yarn, hermes, man, zsh-syntax-highlighting, zsh-autosuggestions, zsh-completions

**Theme:** `powerlevel10k/powerlevel10k`

Preloads `zsh/computil` (`zmodload -i zsh/computil 2>/dev/null || true`) after sourcing `oh-my-zsh.sh` so Tab completion doesn't fail lazily after a Zsh upgrade.

---

### `.p10k.zsh`

Pure-style Powerlevel10k prompt.

**Left prompt:** `context`, `dir`, `vcs`, `command_execution_time`, then newline + `virtualenv`, `prompt_char` (❯/❮)

**Styling:** magenta on success, red on failure; inserts blank line before each prompt; transparent background.

**Git:** no auto-fetch (`PURE_GIT_PULL=0` equivalent).

---

### `.gitconfig`

| Setting | Value |
|---|---|
| editor | `code --wait` |
| pager | `delta` |
| defaultBranch | `main` |
| pull.rebase | `true` |
| delta.side-by-side | `true` |
| delta.line-numbers | `true` |
| merge.conflictstyle | `zdiff3` |

**URL rewrites:** `git://` → `https://`; `https://github.com/` → `git@github.com:` (SSH preferred)

**Alias:** `tree` — pretty graph log

**Tools:** VS Code for both diff and merge

---

### `.config/nvim/init.lua`

- Bootstraps `lazy.nvim` (clones from GitHub if absent)
- Leader: `Space`, Local leader: `\`
- Clipboard: unset (not shared with system)
- Loads plugins from `lua/plugins.lua`

**Plugins:** `kylechui/nvim-surround` (stable tag)

---

### `.wezterm.lua`

**Default domain:** local on macOS/Linux; on Windows, `WSL:Ubuntu-24.04` when available, otherwise the first detected WSL distribution

**Font:** Maple Mono NF (14pt) with JetBrains Mono fallback

**Theme:** Catppuccin Mocha; scrollbar enabled; 8px padding; BlinkingBlock cursor

**Keybindings (ALT-prefix):**

| Key | Action |
|---|---|
| ALT+Shift+H/J/K/L | Split pane left/down/up/right |
| ALT+H/J/K/L | Navigate panes |
| ALT+T / ALT+W | New tab / Close tab |
| ALT+1-9 | Go to tab N |
| ALT+[/] | Prev/Next tab |
| ALT+Q | Close pane |
| ALT+Z | Zoom pane |
| ALT+U/D | Scroll half-page up/down |

---

### `.config/alacritty/alacritty.toml`

**Font:** Maple Mono NF, 14pt

**Theme:** Catppuccin Mocha — background `#1E1E2E`, foreground `#CDD6F4`

---

### `.config/zellij/config.kdl`

**Theme:** catppuccin-mocha (from `themes/catppuccin.kdl`)

`show_startup_tips = false`; `clear-defaults = true` on all keybinding modes

**Mode keybindings (vim-style hjkl throughout):**

| Mode | Notable bindings |
|---|---|
| Pane | hjkl navigate, d/r new pane down/right, f fullscreen, z frames, w float |
| Tab | hjkl navigate, 1-9 jump, n new, x close, r rename |
| Resize | hjkl resize, +/-  grow/shrink all |
| Scroll | hjkl scroll, s search, e edit scrollback |
| Search | n/p next/prev, c/o/w toggle case/whole-word/wrap |
| Global | Ctrl+G lock, Ctrl+Q quit, Ctrl+P/T/N/S/B/H switch modes |

**Plugins:** compact-bar, configuration, filepicker (strider), plugin-manager, session-manager, status-bar, tab-bar, welcome-screen

---

### `.config/herdr/config.toml`

Herdr uses the `catppuccin-mocha` theme and `ctrl+a` prefix. Use `hjkl` to focus panes and `Shift+hjkl` to resize them. `ctrl+b` opens Keyhints and `prefix+f` opens Herdr Bar. Scope manages the sidebar rows on startup. Auto Title names tabs and panes. Use `prefix+u` to jump to a waiting agent and `prefix+comma` for Scope settings.

`install_herdr_plugins` in `install.sh` installs `vuhuucuong/herdr-keyhints`, `jeffarese/herdr-bar`, `kryptamine/herdr-auto-title` (stable), and `kriuchkov/herdr-scope` (release).

---

### `.tmux.conf`

**Prefix:** Ctrl+B (secondary: Ctrl+A)

**Plugins (TPM):** catppuccin/tmux (mocha, rounded windows), tmux-sensible, tmux-fzf, tmux-pain-control

**Status:** Application, CPU, Session, Uptime, Battery; mouse enabled

---

## Shell Aliases Summary

| Alias | Expands to | Condition |
|---|---|---|
| `ls` | `eza` | eza installed |
| `ze` | `zellij` | zellij installed |
| `h`, `he` | `herdr` | herdr installed |
| `c` | `code` | code installed |
| `cleanWSL` | delete `*:Zone.Identifier` files | WSL only |
| `open [target]` | Windows defaults for HTTP(S) and HTML/XHTML, otherwise Explorer | WSL only (function) |
| `zc [dir]` | zoxide (`z "$@" \|\| return`) + `code .` | function |

## Platform Matrix

| Feature | macOS | Linux | WSL |
|---|---|---|---|
| Homebrew path | `/opt/homebrew/bin/brew` | `/home/linuxbrew/.linuxbrew/bin/brew` | `/home/linuxbrew/.linuxbrew/bin/brew` |
| eza/zellij install | Homebrew | Homebrew | Homebrew |
| WezTerm domain | `local` | `local` | `WSL:Ubuntu-24.04` or first detected WSL distro |
| Browser defaults | Unchanged | Unchanged | Follow Windows associations (XDG and `BROWSER`) |
| Windows PATH aliases | No | No | Yes (VS Code, Cursor, WezTerm) |
| Paste path conversion | No | No | Yes (C:\ → /mnt/c/) |
| `.wezterm.lua` copy | No | No | Yes → `%USERPROFILE%` |
| Alt key composition | Disabled | — | — |
