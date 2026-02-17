#!/usr/bin/env bash
set -euo pipefail

# pomodoro-enforcer installer
# Run from the pomodoro-enforcer directory

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"
SERVICE_DIR="$HOME/.config/systemd/user"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/pomodoro-enforcer"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/pomodoro-enforcer"

echo "=== Pomodoro Enforcer Installer ==="

# Create directories
mkdir -p "$BIN_DIR" "$SERVICE_DIR" "$CONFIG_DIR" "$STATE_DIR"
mkdir -p "$CONFIG_DIR/backgrounds"

# Install scripts
install -m 755 "$SCRIPT_DIR/pomodoro-daemon.py" "$BIN_DIR/"
install -m 755 "$SCRIPT_DIR/pomoctl.py" "$BIN_DIR/"
install -m 755 "$SCRIPT_DIR/pomodoro-waybar.py" "$BIN_DIR/"

# Install systemd service
cp "$SCRIPT_DIR/pomodoro-enforcer.service" "$SERVICE_DIR/"

# Reload systemd
systemctl --user daemon-reload

echo ""
echo "Installed:"
echo "  $BIN_DIR/pomodoro-daemon.py"
echo "  $BIN_DIR/pomoctl.py"
echo "  $BIN_DIR/pomodoro-waybar.py"
echo "  $SERVICE_DIR/pomodoro-enforcer.service"
echo ""
echo "=== Next steps ==="
echo ""
echo "1. Start the daemon:"
echo "   systemctl --user enable --now pomodoro-enforcer"
echo ""
echo "2. Add to your waybar config (merge with existing):"
echo "   - Module config: see waybar-module.jsonc"
echo "   - Add 'custom/pomodoro' to your bar's 'modules-right' (or wherever)"
echo "   - CSS: append waybar-pomodoro.css to your style.css"
echo ""
echo "3. USB override key setup:"
echo "   a. Plug in a USB stick"
echo "   b. Run: lsblk -f  (note the UUID)"
echo "   c. Edit 99-pomodoro-override.rules — replace YOUR_USB_UUID"
echo "   d. sudo mkdir -p /mnt/override-key"
echo "   e. sudo cp 99-pomodoro-override.rules /etc/udev/rules.d/"
echo "   f. sudo udevadm control --reload-rules"
echo "   g. Mount the USB, run: touch /mnt/override-key/unlock.token"
echo "   h. Unmount and stash it across the house"
echo ""
echo "4. Break backgrounds:"
echo "   Run: ./download-backgrounds.sh"
echo "   Downloads 20 curated landscape wallpapers from Lorem Picsum (no API key)."
echo "   Or drop your own images into $CONFIG_DIR/backgrounds/"
echo "   Supported formats: jpg, jpeg, png, bmp, gif, webp"
echo "   If the directory is empty, falls back to a blurred screenshot."
echo ""
echo "5. Test:"
echo "   pomoctl.py status"
echo "   pomoctl.py start"
echo ""
echo "6. Optional — customize timings:"
echo "   pomoctl.py set work_duration 1500    # 25 min (in seconds)"
echo "   pomoctl.py set short_break 300       # 5 min"
echo "   pomoctl.py set long_break 900        # 15 min"
echo "   pomoctl.py set grace_period 30       # warning before lock"
echo ""
