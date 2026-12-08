# Development Environment Configuration Scripts

This repository contains a collection of scripts to automate the setup of development environments on Linux (Ubuntu/Debian, WSL, Android arm64) and macOS.

### Installation

Clone the repository and run the entry point — it picks the setup for the current platform:
```bash
git clone https://github.com/DipodDP/ubuntu_config.git
cd ubuntu_config/
./install.sh
```

| Platform | Script | Platform-specific steps |
|---|---|---|
| macOS | `macos_config.sh` | Homebrew, casks, macOS preferences (see below) |
| Linux x86_64 | `scripts/linux_config.sh` | — |
| WSL | `scripts/linux_config.sh` | `xdg-open` → `wslview` (`wslu`), or an `explorer.exe` wrapper where `wslu` isn't packaged (Ubuntu 26.04) |
| Linux arm64 (Android proot, SBC) | `scripts/linux_config.sh` | arm64 binaries; installs `sudo` when run as root without it |

## Linux Development Environment

### Description

`scripts/linux_config.sh` detects the CPU architecture (`x86_64`/`arm64`) and WSL, then:

1.  Creates an admin user (if requested) and updates the system. Run as root, it then continues the setup as the new user (on WSL also making them the default user), so configs land in their home, not `/root`.
2.  Installs utilities: `git`, `curl`, `ripgrep`, `netcat`, `bat`, `lsof`, `htop`, `tmux`, `fd-find`, `jq`, `tree`, `eza`, `lazygit`, compilers (`make`, `gcc`, `g++`).
3.  Sets up Zsh with Oh My Zsh, Powerlevel10k, `zsh-autosuggestions`, `zsh-syntax-highlighting`, `zoxide` and aliases.
4.  Installs the tmux config (gpakosz/.tmux) with OSC 52 clipboard support.
5.  Configures GIT, generates an ed25519 SSH key and optionally configures a remote server alias.
6.  Installs Python 3.13 with `uv` and Node.js LTS + `pnpm` with `fnm` (same managers work on x86_64 and arm64).
7.  Installs `nvim` from the official release tarball for the detected architecture.
8.  Optionally installs the fly.io CLI and the GitHub CLI (`gh`, latest from GitHub's apt repo).

All steps are safe to re-run.

### Usage

To run the Linux setup directly:
```bash
./scripts/linux_config.sh
```

To configure an SSH connection alias:
```bash
./scripts/ssh.sh
```

WSL DNS needs no setup: current WSL tunnels DNS through Windows (resolver `10.255.255.254`). If a VPN still breaks it, or you want to reach Windows services as `localhost`, set mirrored networking in `%USERPROFILE%\.wslconfig` and run `wsl --shutdown`:
```ini
[wsl2]
networkingMode=mirrored
dnsTunneling=true
```

---

## macOS Development Environment

A comprehensive setup script for bootstrapping a macOS development environment.

### Description

The main script (`macos_config.sh`) automates the installation and configuration of a wide range of development tools and system preferences on macOS.

Key features include:
-   **Core Tools**: Installs Homebrew, Git, and essential CLI utilities (`ripgrep`, `fd`, `bat`, `eza`, `neovim`, etc.).
-   **Shell Environment**: Sets up Zsh with Oh My Zsh, Powerlevel10k theme, and useful plugins (`zsh-autosuggestions`, `zsh-syntax-highlighting`, `zoxide`).
-   **Development Runtimes**: Configures isolated development environments for Python (with `pyenv`) and Node.js (with `fnm`). Also supports Rust via `rustup` and Go for CLI tools.
-   **Gemini CLI**: Optionally installs the `gemini-cli` for interacting with Google's Gemini models.
-   **Editors**: Optionally installs VS Code and/or Cursor, and sets up a Neovim configuration (`nvscode`).
-   **Productivity Tools**: Optionally installs Rectangle for window management, Raycast as a Spotlight replacement, Maccy for clipboard history, and more.
-   **System Tweaks**: Optionally configures macOS preferences for a better development experience (e.g., fast key repeat, showing hidden files, freeing up port 5000).

### Usage

First, make the scripts executable:
```bash
chmod +x scripts/*.sh
```

To run the interactive setup:
```bash
./macos_config.sh
```
The script will prompt you for each major section to be installed.

**Silent Mode (unattended installation)**

To run the script in a non-interactive "silent mode" that installs essential development tools without prompts, use the `--silent` or `all` parameter:
```bash
./macos_config.sh --silent
```
or
```bash
./macos_config.sh all
```

In silent mode:
- **Essential tools are installed automatically**: Homebrew, CLI tools (git, wget, curl, ripgrep, fd, bat, eza, etc.), Zsh with Oh My Zsh, Tmux, Python with pyenv, Node.js with fnm, Rust with rustup, and OrbStack
- **Optional components are skipped**: Proxy configuration, Git user configuration, GitHub CLI, SSH key generation, code editors (VS Code, Cursor, Neovim), productivity tools (Rectangle, Raycast, Maccy), and macOS system preferences

Use silent mode for automated provisioning of new development machines. For full customization, run in interactive mode (default).

### Extension Management

The repository includes scripts to manage VSCode and Cursor extensions, making it easy to sync your extensions across machines.

**Export your current extensions** (run this on a machine with extensions already installed):
```bash
./scripts/editors_export_extensions.sh
```
This will export all installed extensions to `config/vscode_extensions.txt`.

**Import extensions** (automatic during bootstrap):
When you run `./macos_config.sh` and choose to install VSCode or Cursor, extensions from the tracked list will be automatically installed.

**Manual import** (if needed):
```bash
# The install_extensions function is called automatically by editors_setup.sh
# Extensions are installed from config/vscode_extensions.txt
```

### Additional Scripts

-   `scripts/macos_fish_setup.sh`: Optional setup for the Fish shell.
-   `scripts/macos_remote_access.sh`: Optional setup for remote access using NoMachine and Tailscale.
-   `scripts/gemini_setup.sh`: Optional setup for the Gemini Account Switcher.
-   `scripts/editors_setup.sh`: Optional setup for VS Code, Cursor, and Neovim with automatic extension installation.
-   `scripts/editors_export_extensions.sh`: Export currently installed VSCode/Cursor extensions to a tracked file.
-   `scripts/git_setup.sh`: Optional setup for GIT, Lazygit and GitHub CLI (`gh`).
-   `scripts/python_setup.sh`: Optional setup for Python with pyenv.
-   `scripts/node_setup.sh`: Optional setup for Node.js with fnm.
-   `scripts/rust_setup.sh`: Optional setup for Rust with rustup.
-   `scripts/orbstack_setup.sh`: Optional setup for OrbStack.
-   `scripts/productivity_tools_setup.sh`: Optional setup for productivity tools.
-   `scripts/zsh_setup.sh`: Optional setup for Zsh with Oh My Zsh, plugins, and aliases.
-   `scripts/tmux_setup.sh`: Optional setup for Tmux.
-   `scripts/proxy_setup.sh`: Optional setup for proxy configuration.
-   `scripts/ssh_setup.sh`: Optional setup for SSH key generation and remote server access.
-   `scripts/preferences/macos_preferences_setup.sh`: Optional setup for macOS system preferences.
-   `scripts/cli_tools_setup.sh`: Optional setup for essential CLI tools.

For more detailed information, including tips for developers new to macOS, see [README_MACOS.md](README_MACOS.md).
