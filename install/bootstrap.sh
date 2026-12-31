#!/usr/bin/env bash
# =============================================================================
# Ops Kit — remote bootstrap (always latest, one command = everything)
#   curl -fsSL https://raw.githubusercontent.com/feelthefusion/ops-kit/main/install/bootstrap.sh | bash
#   ... | bash -s -- claude | hermes | both
# Clones to ~/.ops-kit (or pulls), then installs the requested hosts.
# =============================================================================
set -euo pipefail
TARGET="${1:-both}"
KIT_DIR="${KIT_DIR:-$HOME/.ops-kit}"
REPO="${OPS_KIT_REPO:-https://github.com/feelthefusion/ops-kit.git}"
command -v git >/dev/null 2>&1 || { echo "✗ git required"; exit 1; }
if [ -d "$KIT_DIR/.git" ] || [ -L "$KIT_DIR" ]; then
    echo "▶ updating $KIT_DIR"
    git -C "$KIT_DIR" pull --ff-only --quiet || echo "  ⚠ pull failed — using local checkout"
else
    echo "▶ cloning into $KIT_DIR"
    git clone --quiet "$REPO" "$KIT_DIR"
fi
export KIT_NO_PULL=1
case "$TARGET" in
    claude) exec bash "$KIT_DIR/install/install.sh" ;;
    hermes) exec bash "$KIT_DIR/install/hermes.sh" ;;
    both)   bash "$KIT_DIR/install/install.sh" && exec bash "$KIT_DIR/install/hermes.sh" ;;
    *) echo "✗ unknown target '$TARGET' (claude | hermes | both)"; exit 1 ;;
esac
