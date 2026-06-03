#!/usr/bin/env bash
set -euo pipefail

PLIST_LABEL="com.rex.v2ray"
PLIST_PATH="$HOME/Library/LaunchAgents/${PLIST_LABEL}.plist"
INSTALL_DIR="/usr/local/opt/v2ray"
BIN_DIR="/usr/local/bin"

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info() { echo -e "${GREEN}==>${NC} $*"; }
warn() { echo -e "${YELLOW}warn:${NC} $*"; }

echo "This will remove:"
echo "  • LaunchAgent plist ($PLIST_PATH)"
echo "  • v2start / v2stop / v2status from $BIN_DIR"
echo "  • $INSTALL_DIR (binary, geo data, logs)"
echo "  • Config symlink (config files in iCloud are NOT touched)"
echo
read -rp "Continue? [y/N]: " CONFIRM
[[ "$CONFIRM" =~ ^[Yy]$ ]] || { echo "Aborted."; exit 0; }

# Stop and unload
if launchctl list "$PLIST_LABEL" &>/dev/null; then
  info "Stopping v2ray..."
  launchctl bootout "gui/$(id -u)/$PLIST_LABEL" 2>/dev/null || true
fi

# Remove plist
[[ -f "$PLIST_PATH" ]] && { rm "$PLIST_PATH"; info "Removed $PLIST_PATH"; }

# Remove control scripts
for cmd in v2start v2stop v2status; do
  [[ -f "$BIN_DIR/$cmd" ]] && { sudo rm "$BIN_DIR/$cmd"; info "Removed $BIN_DIR/$cmd"; }
done

# Remove install dir
if [[ -d "$INSTALL_DIR" ]]; then
  read -rp "Remove $INSTALL_DIR (binary + geo data + logs)? [y/N]: " REMOVE_DIR
  if [[ "$REMOVE_DIR" =~ ^[Yy]$ ]]; then
    sudo rm -rf "$INSTALL_DIR"
    info "Removed $INSTALL_DIR"
  else
    warn "Kept $INSTALL_DIR"
  fi
fi

info "Uninstall complete."
