#!/bin/bash
# Linux setup: Ubuntu/Debian on x86_64, WSL, and arm64 (Android proot, SBCs)
set -e

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)
cd

# Platform detection
case "$(uname -m)" in
  x86_64) ARCH=x86_64 ;;
  aarch64|arm64) ARCH=arm64 ;;
  *) echo "Error: unsupported architecture $(uname -m)"; exit 1 ;;
esac
IS_WSL=false
grep -qi microsoft /proc/version 2>/dev/null && IS_WSL=true
echo "Detected: Linux $ARCH (WSL: $IS_WSL)"

# Root shells (e.g. proot-distro on Android) often ship without sudo
if [ "$(id -u)" = 0 ] && ! command -v sudo &>/dev/null; then
  apt update && apt install -y sudo
fi

# Setting locale
if command -v update-locale &>/dev/null; then
  sudo update-locale LANG=C.UTF-8
fi

# Creating user (skipped when root has already handed the setup over to the new user)
[ -n "$SKIP_USER_CREATION" ] || read -p "Do you want to create admin users? (y/N): " choice

if [ "$choice" = "y" ]; then
  read -p "Enter user name: " user_name
  id "$user_name" &>/dev/null || sudo adduser "$user_name"
  sudo usermod -aG sudo "$user_name"

  # Running as root: make the new user the WSL default and continue the setup as that user,
  # so shell/runtime configs land in their home instead of /root
  if [ "$(id -u)" = 0 ]; then
    if [ "$IS_WSL" = true ]; then
      if grep -q '^default=' /etc/wsl.conf 2>/dev/null; then
        sed -i "s/^default=.*/default=$user_name/" /etc/wsl.conf
      else
        printf '\n[user]\ndefault=%s\n' "$user_name" >> /etc/wsl.conf
      fi
      echo "WSL default user set to $user_name (applies after 'wsl --shutdown')"
    fi
    user_home=$(getent passwd "$user_name" | cut -d: -f6)
    cp -rT "$SCRIPT_DIR/.." "$user_home/ubuntu_config"
    chown -R "$user_name:" "$user_home/ubuntu_config"
    echo "Continuing setup as $user_name..."
    exec su - "$user_name" -c "SKIP_USER_CREATION=1 bash ~/ubuntu_config/scripts/linux_config.sh"
  fi
fi

# Update the system
sudo apt update
sudo apt upgrade -y

# install utils
sudo apt install -y git curl wget ripgrep netcat-traditional bat lsof htop tmux fd-find unzip gpg jq tree

# install compilers
sudo apt install -y make gcc g++

# install shell features
sudo apt install -y zsh
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  sh -c "$(curl -fsSL https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi
ZSH_CUSTOM=${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}
[ -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ] || git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
[ -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ] || git clone https://github.com/zsh-users/zsh-syntax-highlighting "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
[ -d "$ZSH_CUSTOM/themes/powerlevel10k" ] || git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$ZSH_CUSTOM/themes/powerlevel10k"
sed -i 's/^plugins=(git)$/plugins=(git zsh-autosuggestions zsh-syntax-highlighting docker npm)/' ~/.zshrc
sed -i 's/^ZSH_THEME="robbyrussell"$/ZSH_THEME="powerlevel10k\/powerlevel10k"/' ~/.zshrc

if [ "$(basename "$SHELL")" != "zsh" ]; then
  sudo chsh -s "$(command -v zsh)" "$(id -un)" || echo "Warning: chsh failed, run 'chsh -s $(command -v zsh)' manually"
fi

sudo mkdir -p /etc/apt/keyrings
# eza: distro package where it exists (Ubuntu 24.04+, Debian 13+), else the upstream repo
if ! apt-cache policy eza | grep -q 'Candidate: [0-9]'; then
  wget -qO- https://raw.githubusercontent.com/eza-community/eza/main/deb.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/gierens.gpg
  echo "deb [signed-by=/etc/apt/keyrings/gierens.gpg] http://deb.gierens.de stable main" | sudo tee /etc/apt/sources.list.d/gierens.list
  sudo chmod 644 /etc/apt/keyrings/gierens.gpg /etc/apt/sources.list.d/gierens.list
  sudo apt update
fi
sudo apt install -y eza

[ -f ~/.zprofile ] || cp ~/.profile ~/.zprofile

if ! grep -q ".local/bin" ~/.zprofile; then
  cat >> ~/.zprofile <<'EOF'
if [ -d "$HOME/bin" ] ; then
    PATH="$HOME/bin:$PATH"
fi

if [ -d "$HOME/.local/bin" ] ; then
    PATH="$HOME/.local/bin:$PATH"
fi
EOF
fi

if ! grep -q "usr/local/bin" ~/.zprofile; then
  cat >> ~/.zprofile <<'EOF'
if [ -d "/usr/local/bin" ] ; then
    PATH="/usr/local/bin:$PATH"
fi
EOF
fi

curl -sS https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
if ! grep -q 'eval "$(zoxide init zsh)"' ~/.zshrc; then
  echo 'eval "$(zoxide init zsh)"' | tee -a ~/.zshrc
fi

# Shell settings (Debian ships bat as batcat and fd as fdfind)
if ! grep -q -E -e "cls=|bat=|tree=" ~/.zshrc; then
  echo "alias cls='clear'" | tee -a ~/.bash_aliases | tee -a ~/.zshrc
  echo "alias bat='batcat'" | tee -a ~/.bash_aliases | tee -a ~/.zshrc
  echo "alias fd='fdfind'" | tee -a ~/.bash_aliases | tee -a ~/.zshrc
  echo "alias tree='eza -lF --tree --icons'" | tee -a ~/.bash_aliases | tee -a ~/.zshrc
  echo "alias ls='eza -F --icons'" | tee -a ~/.bash_aliases | tee -a ~/.zshrc
  echo "alias ll='eza -lhHF --icons'" | tee -a ~/.bash_aliases | tee -a ~/.zshrc
  echo "alias la='eza -alhHF --icons'" | tee -a ~/.bash_aliases | tee -a ~/.zshrc
fi

# Install Tmux config
if [ ! -d "$HOME/.tmux" ]; then
  git clone https://github.com/gpakosz/.tmux.git ~/.tmux
  ln -s -f ~/.tmux/.tmux.conf ~/.tmux.conf
  cp ~/.tmux/.tmux.conf.local ~/.tmux.conf.local
fi

if ! grep -q "set-clipboard\|terminal-features" ~/.tmux.conf.local; then
  cat >> ~/.tmux.conf.local <<'EOF'
# Settings for clipboard OSC 52 support
set -s set-clipboard on
set -as terminal-features ',$TERM'
EOF
fi

if ! grep -q "session()" ~/.zshrc; then
  echo 'session() { sh ~/projects/tmux-sessions/"$1".sh; }' | tee -a ~/.bashrc | tee -a ~/.zshrc
fi

if ! grep -q "export EDITOR" ~/.zshrc; then
  echo 'export EDITOR="nvim"' | tee -a ~/.bashrc | tee -a ~/.zshrc
fi

# WSL integration
if [ "$IS_WSL" = true ]; then
  # wslu isn't packaged for every release (none for 26.04): fall back to explorer.exe
  if sudo apt install -y wslu; then
    sudo ln -sf /usr/bin/wslview /usr/local/bin/xdg-open
  else
    sudo tee /usr/local/bin/xdg-open >/dev/null <<'EOF'
#!/bin/sh
# Open a URL or path with the Windows default app (explorer.exe always exits 1)
case "$1" in *://*) explorer.exe "$1" ;; *) explorer.exe "$(wslpath -w "$1")" ;; esac
exit 0
EOF
    sudo chmod 755 /usr/local/bin/xdg-open
  fi
fi

# Install fly.io CLI
read -p "Do you want to install fly.io CLI? (y/N): " choice
if [ "$choice" = "y" ]; then
  curl -L https://fly.io/install.sh | sh
  if ! grep -q "FLYCTL_INSTALL" ~/.zshrc; then
    echo 'export FLYCTL_INSTALL="$HOME/.fly"' | tee -a ~/.bashrc | tee -a ~/.zshrc
    echo 'export PATH="$FLYCTL_INSTALL/bin:$PATH"' | tee -a ~/.bashrc | tee -a ~/.zshrc
  fi
fi

# Install GitHub CLI from GitHub's own repo (distro packages lag behind)
read -p "Do you want to install GitHub CLI (gh)? (y/N): " choice
if [ "$choice" = "y" ]; then
  wget -qO- https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list
  sudo chmod 644 /etc/apt/keyrings/githubcli-archive-keyring.gpg /etc/apt/sources.list.d/github-cli.list
  sudo apt update
  sudo apt install -y gh
fi

# GIT config
read -p "Do you want to configure GIT? (y/N): " choice

if [ "$choice" = "y" ]; then
  read -p "What is your GIT email?: " git_email
  git config --global user.email "$git_email"
  read -p "What is your GIT name?: " git_name
  git config --global user.name "$git_name"
  git config --global alias.st status
  git config --global alias.unstage 'reset HEAD --'
fi

# install Lazygit
LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": "v\K[^"]*')
curl -Lo lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${LAZYGIT_VERSION}_Linux_${ARCH}.tar.gz"
tar xf lazygit.tar.gz lazygit
sudo install lazygit /usr/local/bin

if ! grep -q "lg()" ~/.zshrc; then
  cat >> ~/.zshrc <<'EOF'
lg()
{
    export LAZYGIT_NEW_DIR_FILE=~/.lazygit/newdir
    lazygit "$@"

    if [ -f $LAZYGIT_NEW_DIR_FILE ]; then
      cd "$(cat $LAZYGIT_NEW_DIR_FILE)"
      rm -f $LAZYGIT_NEW_DIR_FILE > /dev/null
    fi
}
EOF
fi

# Install Python 3.13 with uv (prebuilt for x86_64 and arm64, no PPA)
curl -LsSf https://astral.sh/uv/install.sh | sh
~/.local/bin/uv python install 3.13

# Install Node.js LTS and pnpm with fnm
curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell
if ! grep -q "fnm env" ~/.zshrc; then
  cat >> ~/.zshrc <<'EOF'

# fnm configuration
export PATH="$HOME/.local/share/fnm:$PATH"
eval "$(fnm env --use-on-cd)"
EOF
fi
export PATH="$HOME/.local/share/fnm:$PATH"
eval "$(fnm env --shell bash)"  # no shell inference: fails under su/non-tty
fnm install --lts
fnm default lts-latest
npm install -g npm@latest pnpm

# Install LSP
# npm i -g pyright

# Install from a download link
# wget download-link
# sudo dpkg -i downloaded-file-name.deb
# sudo apt install -f -y

# Install from source code
# git clone git-repository-link
# cd repository-folder
# ./configure
# make
# sudo make install

# Install nvim (official tarball, no FUSE needed)
curl -Lo nvim.tar.gz "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-${ARCH}.tar.gz"
sudo rm -rf "/opt/nvim-linux-${ARCH}"
sudo tar -C /opt -xzf nvim.tar.gz
sudo ln -sf "/opt/nvim-linux-${ARCH}/bin/nvim" /usr/local/bin/nvim
nvim --version | head -1

# Install nvim config
mkdir -p ~/.config/nvim
# git clone https://github.com/nvim-lua/kickstart.nvim.git ~/.config/nvim
# git clone --depth 1 https://github.com/AstroNvim/AstroNvim ~/.config/nvim
# git clone https://github.com/DipodDP/astro_config.git ~/.config/nvim/lua/user
if [ "$HOME" != "/root" ]; then
  sudo mkdir -p /root/.config/
  sudo ln -sfn ~/.config/nvim /root/.config/nvim
fi

# Clean up
sudo apt autoremove -y
sudo apt autoclean
rm -f nvim.tar.gz lazygit lazygit.tar.gz

#SSH key generation
if [ -n "$git_email" ]; then
  ssh-keygen -t ed25519 -C "$git_email"

  printf '\033]52;c;%s\007' "$(base64 -w0 < ~/.ssh/id_ed25519.pub)"
  echo "SSH key for Github (already in your system buffer): "
  cat ~/.ssh/id_ed25519.pub
fi

# Configure access to a remote server by SSH
bash "$SCRIPT_DIR/ssh.sh"

echo "Installation completed!"
