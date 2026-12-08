#!/bin/bash
# Entry point: picks the setup for the current platform
set -e

DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)

case "$(uname -s)" in
  Darwin) exec bash "$DIR/macos_config.sh" "$@" ;;
  Linux) exec bash "$DIR/scripts/linux_config.sh" "$@" ;;
  *) echo "Error: unsupported OS $(uname -s)"; exit 1 ;;
esac
