# Dotfiles

Personal dotfiles for macOS, Linux, and WSL (Windows Subsystem for Linux).

![Shell screenshot](./shell.png)

## What's Included

| File/Dir | Description |
|---|---|
| `.zshrc` | Zsh entry point — loads env, Homebrew, plugins, tool evals, keybindings, and prompt |
| `.p10k.zsh` | [Powerlevel10k](https://github.com/romkatv/powerlevel10k) prompt config |
| `.tmux.conf` | Tmux terminal multiplexer settings |
| `.wezterm.lua` | WezTerm terminal emulator config (Catppuccin Mocha, Maple Mono NF, pane/tab keybindings) |
| `.gitconfig` | Git config with aliases and settings |
| `.gitignore` | Global gitignore |
| `.editorconfig` | Consistent coding style across editors |
| `.config/nvim/` | Neovim config (`init.lua` + plugins) |
| `.config/zellij/` | Zellij terminal multiplexer config with Catppuccin theme |
| `.config/alacritty/` | Alacritty terminal emulator config |
| `.scripts/` | Zsh startup scripts and the WSL browser launcher |
| `.docker/config.json` | Docker CLI config |
| `.config/herdr/` | Herdr terminal layout, shortcuts, and plugins |

Agent settings and integration hooks are maintained in `~/code/agents`.
Run `~/code/agents/install.sh --configs --dry-run` to preview them and
`~/code/agents/install.sh --configs` to install. Add `--with-tools` to
install a missing Antigravity CLI and register Herdr integrations.

### Zsh plugins (via oh-my-zsh)

- Auto-cloned custom plugins: `zsh-syntax-highlighting`, `zsh-autosuggestions`, `zsh-completions`
- Theme: `powerlevel10k/powerlevel10k`
- oh-my-zsh plugins: `git`, `pip`, `command-not-found`, `vi-mode`, `brew`, `docker-compose`, `docker`, `fzf`, `gem`, `node`, `nvm`, `sudo`, `yarn`, `hermes`, `man`

### Tools initialized in shell

| Tool | Purpose |
|---|---|
| [fzf](https://github.com/junegunn/fzf) | Fuzzy finder |
| [zoxide](https://github.com/ajeetdsouza/zoxide) | Smarter `cd` |
| [atuin](https://github.com/atuinsh/atuin) | Shell history sync & search |
| [nvm](https://github.com/nvm-sh/nvm) | Node version manager |
| [pyenv](https://github.com/pyenv/pyenv) | Python version manager |

---

## Prerequisites

Install these **before** running `install.sh`.

### 1. Zsh

```bash
# Ubuntu/Debian
sudo apt install zsh
chsh -s $(which zsh)
```

Verify: `echo $SHELL` should output `/usr/bin/zsh` (re-login if needed).

### 2. git & curl

- **macOS:** `xcode-select --install` (or `brew install git curl`)
- **Ubuntu/Debian:** `sudo apt-get install -y git curl`

### 3. Homebrew

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Works on both Linux and macOS. See [brew.sh](https://brew.sh) for details.

### 4. Nerd Font

WezTerm, Alacritty, and the Zellij web client use **Maple Mono NF**. Install the NF variant from the [Maple Mono installation guide](https://github.com/subframe7536/maple-font#install). For WSL2, install it on Windows.

### 5. WezTerm (optional)

Download from [wezfurlong.org/wezterm](https://wezfurlong.org/wezterm/installation.html).

The same config supports macOS, Linux, and Windows. On Windows it launches the
`Ubuntu-24.04` WSL distribution when available, falling back to the first
detected WSL distribution. The install script automatically copies
`.wezterm.lua` to your Windows user profile (`%USERPROFILE%`) when running
inside WSL. It also installs Herdr Scope’s **Herdr Agent Icons Max** font for
your Windows account so WezTerm can render agent logos in Herdr Bar.

---

## Installation

```bash
git clone https://github.com/your-username/dotfiles.git ~/code/dotfiles
cd ~/code/dotfiles
./install.sh
```

The script will:

1. Verify you are running Zsh
2. Check prerequisites (`git`, `curl`, `brew`)
3. Install oh-my-zsh if not present (non-interactive, keeping existing `.zshrc`)
4. Install APT packages (Linux only)
5. Install Homebrew packages
6. Install Herdr plugins (`herdr-keyhints`, `herdr-bar`, `herdr-auto-title`, `herdr-scope`)
7. Back up conflicting files to `~/.backup` and copy `home/` to `$HOME` (via `rsync`)
8. Use Windows defaults for web links and HTML/XHTML files (WSL only)
9. Copy `.wezterm.lua` and Herdr Agent Icons Max font to the Windows profile (WSL only)
10. Reload active configs (Herdr/Tmux if running) and reload the Zsh shell (`exec zsh` when run interactively, or in-place via `source ./install.sh`)

### Windows browser and file associations on WSL

The installer registers `wsl-browser.desktop` for HTTP, HTTPS, HTML and XHTML
in the current WSL account. If `powershell.exe`, `wslpath` or `xdg-mime` is
unavailable, the installer warns and skips registration.

In a new Zsh session, `$BROWSER` points to `~/.scripts/wsl-browser`. It uses
Windows PowerShell's `Start-Process` to open each target with its current
Windows default application. HTML and XHTML can open in different browsers.
Changing defaults in Windows takes effect on the next launch. Installation
leaves Windows settings and installed browsers unchanged.

The launcher converts WSL paths and file URIs to Windows paths with `wslpath`.
File URI queries and fragments are dropped when opening the file. HTTP and
HTTPS URLs retain their queries and fragments. The WSL `open` function uses
the launcher for web links and HTML/XHTML files and Explorer for other files
and directories.

```bash
xdg-settings get default-web-browser  # wsl-browser.desktop
xdg-open https://example.com
open http://localhost:3000
open "my report.html"
"$BROWSER" "my report.xhtml"
```

### Packages installed automatically

**APT (Linux only)**

`curl` `gcc` `htop` `iperf3` `lsof` `progress` `rsync` `unzip` `vim` `wget` (WSL also installs `xdg-utils` and, when available, `tzdata-legacy`)

**Homebrew — Common / Linux**

`atuin` `bat` `claude-code` `delta` `eza` `fd` `fzf` `herdr` `hermes-agent` `jq` `neovim` `nvm` `oven-sh/bun/bun` `pnpm` `pyenv` `ripgrep` `rust` `shfmt` `yarn` `zellij` `zoxide`

**Homebrew — macOS**

All common packages above, plus: `docker` `docker-compose` `iperf3` `rsync` `unzip`

> Already-installed packages are skipped automatically — safe to re-run.
