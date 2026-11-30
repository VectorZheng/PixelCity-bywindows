#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h}"
"$PROJECT_DIR/scripts/desktop-host-macos.sh" --daemon "$@"
