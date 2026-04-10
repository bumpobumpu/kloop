#!/bin/bash
# auto-connect-midi.sh
# Lightweight udev hotplug wrapper for setup-usb-midi.sh.
#
# udev RUN scripts execute synchronously with a strict timeout (~5s).
# ALSA also needs a moment to fully register the new device's sequencer
# ports after the control node appears. This script defers the actual
# aconnect work to a background subshell with a short delay, allowing
# udev to return immediately while the connection is made in user space.
#
# Called by: udev/99-kaleidoloop-midi.rules

SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"

(sleep 2 && "$SCRIPT_DIR/setup-usb-midi.sh") &

exit 0
