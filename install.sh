#!/usr/bin/env bash
set -euo pipefail

# ── config ────────────────────────────────────────────────────────────────────
V2RAY_VERSION="${V2RAY_VERSION:-5.47.0}"
INSTALL_DIR="/usr/local/opt/v2ray"
PLIST_LABEL="com.rex.v2ray"
PLIST_PATH="$HOME/Library/LaunchAgents/${PLIST_LABEL}.plist"
BIN_DIR="/usr/local/bin"
ICLOUD_CONFIG="$HOME/Library/Mobile Documents/com~apple~CloudDocs/configurations/v2ray"
DEFAULT_CONFIG="aws-osaka.json"

BOLD=$(tput bold 2>/dev/null || true)
RESET=$(tput sgr0 2>/dev/null || true)
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'

info()    { echo -e "${GREEN}==>${NC} ${BOLD}$*${RESET}"; }
warn()    { echo -e "${YELLOW}warn:${NC} $*"; }
die()     { echo -e "${RED}error:${NC} $*" >&2; exit 1; }

# ── arch ──────────────────────────────────────────────────────────────────────
case "$(uname -m)" in
  arm64)  ARCH="arm64-v8a" ;;
  x86_64) ARCH="64" ;;
  *)      die "unsupported architecture: $(uname -m)" ;;
esac

# ── 1. v2ray binary ───────────────────────────────────────────────────────────
if [[ -x "$INSTALL_DIR/v2ray" ]]; then
  INSTALLED_VER=$("$INSTALL_DIR/v2ray" version 2>/dev/null | awk 'NR==1{print $2}')
  info "v2ray $INSTALLED_VER already installed at $INSTALL_DIR — skipping download"
else
  info "Downloading v2ray $V2RAY_VERSION (darwin-${ARCH})..."
  TMPDIR=$(mktemp -d)
  trap 'rm -rf "$TMPDIR"' EXIT

  ZIP="v2ray-macos-${ARCH}.zip"
  URL="https://github.com/v2fly/v2ray-core/releases/download/v${V2RAY_VERSION}/${ZIP}"
  curl -fsSL --retry 3 -o "$TMPDIR/$ZIP" "$URL" || die "Download failed: $URL"

  unzip -q "$TMPDIR/$ZIP" -d "$TMPDIR/v2ray"

  sudo mkdir -p "$INSTALL_DIR"
  sudo cp "$TMPDIR/v2ray/v2ray" "$INSTALL_DIR/v2ray"
  sudo chmod +x "$INSTALL_DIR/v2ray"

  # geo data
  for f in geoip.dat geosite.dat geoip-only-cn-private.dat; do
    [[ -f "$TMPDIR/v2ray/$f" ]] && sudo cp "$TMPDIR/v2ray/$f" "$INSTALL_DIR/$f" || true
  done

  info "v2ray $V2RAY_VERSION installed to $INSTALL_DIR"
fi

# ── 2. directories ────────────────────────────────────────────────────────────
sudo mkdir -p "$INSTALL_DIR/logs"
sudo chown -R "$(id -un)" "$INSTALL_DIR/logs"

# ── 3. config directory ───────────────────────────────────────────────────────
if [[ -L "$INSTALL_DIR/config" ]]; then
  info "Config symlink already exists: $(readlink "$INSTALL_DIR/config")"
else
  echo
  echo "Where are your v2ray config (.json) files?"
  echo "  1) iCloud Drive  ($ICLOUD_CONFIG)"
  echo "  2) Custom path"
  read -rp "Choice [1]: " CHOICE
  CHOICE="${CHOICE:-1}"

  if [[ "$CHOICE" == "1" ]]; then
    CONFIG_DIR="$ICLOUD_CONFIG"
  else
    read -rp "Config directory path: " CONFIG_DIR
    CONFIG_DIR="${CONFIG_DIR/#\~/$HOME}"
  fi

  [[ -d "$CONFIG_DIR" ]] || die "Config directory not found: $CONFIG_DIR"
  sudo ln -sf "$CONFIG_DIR" "$INSTALL_DIR/config"
  info "Config symlink created → $CONFIG_DIR"
fi

# ── 4. choose startup config ──────────────────────────────────────────────────
CONFIG_ACTUAL=$(readlink "$INSTALL_DIR/config")
echo
echo "Available configs in $CONFIG_ACTUAL:"
ls "$CONFIG_ACTUAL"/*.json 2>/dev/null | xargs -I{} basename {} || true
read -rp "Startup config file name [$DEFAULT_CONFIG]: " CONFIG_FILE
CONFIG_FILE="${CONFIG_FILE:-$DEFAULT_CONFIG}"
[[ -f "$CONFIG_ACTUAL/$CONFIG_FILE" ]] || warn "$CONFIG_FILE not found in config dir — you can fix the plist later"

# ── 5. LaunchAgent plist ──────────────────────────────────────────────────────
info "Installing LaunchAgent plist..."
mkdir -p "$HOME/Library/LaunchAgents"
sed "s|__CONFIG__|$CONFIG_FILE|g" "$(dirname "$0")/com.rex.v2ray.plist" > "$PLIST_PATH"
info "Plist written to $PLIST_PATH"

# ── 6. control scripts ────────────────────────────────────────────────────────
info "Installing v2start / v2stop / v2status to $BIN_DIR..."
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
for cmd in v2start v2stop v2status; do
  sudo cp "$REPO_DIR/$cmd" "$BIN_DIR/$cmd"
  sudo chmod +x "$BIN_DIR/$cmd"
done

# ── 7. load agent ─────────────────────────────────────────────────────────────
echo
read -rp "Load and start v2ray now? [Y/n]: " START_NOW
START_NOW="${START_NOW:-Y}"
if [[ "$START_NOW" =~ ^[Yy]$ ]]; then
  # Unload first if already loaded (ignore errors)
  launchctl bootout "gui/$(id -u)/$PLIST_LABEL" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$PLIST_PATH"
  info "v2ray started. Run 'v2status' to check."
else
  info "Skipped. Run 'v2start' when ready."
fi

echo
echo -e "${GREEN}Done!${NC} Commands: v2start  v2stop  v2status"
