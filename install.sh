#!/bin/bash
# install.sh
# Deploys the Kaleidoloop USB-A MIDI host port feature to the system.
# Must be run as root from the repository root.
#
# Idempotent — safe to run more than once.

set -e

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: This script must be run as root." >&2
    exit 1
fi

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

SCRIPT_DEST=/opt/kaleidoloop/scripts
UDEV_DEST=/etc/udev/rules.d
SYSTEMD_DEST=/etc/systemd/system
PD_MODES=/sdcard/pd/modes
PD_DIR=/sdcard/pd

echo "Installing Kaleidoloop USB-A MIDI support..."

# --- PureData mode (slot 7) ---
install -d "$PD_MODES/7-usb-midi-ctrl"
install -m 0644 "$REPO_DIR/pd/modes/1-usb-midi-ctrl/module.pd" \
    "$PD_MODES/7-usb-midi-ctrl/module.pd"
echo "  Mode installed to $PD_MODES/7-usb-midi-ctrl"

# --- MIDI config ---
install -m 0644 "$REPO_DIR/pd/midi.txt" "$PD_DIR/midi.txt"
echo "  MIDI config installed to $PD_DIR/midi.txt"

# --- Scripts ---
install -d "$SCRIPT_DEST"
install -m 0755 "$REPO_DIR/scripts/setup-usb-midi.sh"   "$SCRIPT_DEST/setup-usb-midi.sh"
install -m 0755 "$REPO_DIR/scripts/auto-connect-midi.sh" "$SCRIPT_DEST/auto-connect-midi.sh"
echo "  Scripts installed to $SCRIPT_DEST"

# --- udev rule ---
install -m 0644 "$REPO_DIR/udev/99-kaleidoloop-midi.rules" "$UDEV_DEST/99-kaleidoloop-midi.rules"
udevadm control --reload-rules
udevadm trigger --subsystem-match=sound
echo "  udev rule installed and reloaded"

# --- systemd service ---
install -m 0644 "$REPO_DIR/systemd/kaleidoloop-midi.service" "$SYSTEMD_DEST/kaleidoloop-midi.service"
systemctl daemon-reload
systemctl enable --now kaleidoloop-midi.service
echo "  systemd service installed and enabled"

echo "Done. Plug in a USB MIDI controller, boot, and select mode 7."
