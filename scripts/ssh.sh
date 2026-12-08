#!/bin/bash
set -e

read -p "Do you want to configure remote access to a remote server by SSH? (y/N): " choice

if [ "$choice" = "y" ]; then
  read -p "Enter the remote server alias name: " server_name
  read -p "Enter the remote server IP address: " ip_address
  read -p "Enter the username for SSH access: " username
  read -p "Enter the SSH port (default is 22): " ssh_port

  # Ensure SSH config directory exists
  mkdir -p ~/.ssh
  chmod 700 ~/.ssh
  touch ~/.ssh/config
  chmod 600 ~/.ssh/config

  # Configure SSH access (skip if the alias already exists, e.g. on a re-run)
  if ! grep -q "^Host $server_name\$" ~/.ssh/config; then
    cat >> ~/.ssh/config <<EOF
Host $server_name
	HostName $ip_address
	User $username
EOF
    if [ -n "$ssh_port" ]; then
      echo "	Port $ssh_port" >> ~/.ssh/config
    fi
  fi

  # ssh-copy-id needs a key: generate one if the git step didn't
  if ! ls ~/.ssh/id_* &>/dev/null; then
    ssh-keygen -t ed25519 -C "$(git config user.email || id -un)" -f ~/.ssh/id_ed25519
  fi

  # Copy SSH key to server
  ssh-copy-id "$server_name"
  echo "SSH access has been configured for remote server $ip_address"
else
  echo "SSH access configuration not requested. Exiting."
fi
