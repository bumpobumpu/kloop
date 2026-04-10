#!/bin/bash
# setup-usb-midi.sh
# Routes USB MIDI devices on the USB-A host port to PureData's ALSA MIDI input.
# Called at boot (after pd starts) and by udev hotplug via auto-connect-midi.sh.
#
# The Kaleidoloop v2 USB-A port was never officially implemented before
# discontinuation. This script provides the missing ALSA wiring so that any
# class-compliant USB MIDI controller plugged into the USB-A port is
# automatically connected to PureData's MIDI input.

LOGFILE=/var/log/kaleidoloop-midi.log
MAX_WAIT=30   # seconds to wait for PureData's ALSA client to appear

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOGFILE"
}

log "setup-usb-midi.sh starting"

# Wait for PureData's ALSA sequencer client to appear.
# PD registers as "Pure Data" in the ALSA client list once it is running
# with the -alsamidi flag.
ELAPSED=0
PD_CLIENT=""
while [ -z "$PD_CLIENT" ] && [ "$ELAPSED" -lt "$MAX_WAIT" ]; do
    PD_CLIENT=$(aconnect -l 2>/dev/null \
        | grep -m1 "^client.*'Pure Data'" \
        | awk -F'[ :]' '{print $2}')
    if [ -z "$PD_CLIENT" ]; then
        sleep 1
        ELAPSED=$((ELAPSED + 1))
    fi
done

if [ -z "$PD_CLIENT" ]; then
    log "ERROR: PureData ALSA client not found after ${MAX_WAIT}s — is pd running with -alsamidi?"
    exit 1
fi

log "Found PureData at ALSA client $PD_CLIENT"

# Connect all kernel-type ALSA MIDI clients to PureData's port 0.
# Kernel-type clients are hardware devices (USB MIDI controllers appear here).
# Clients 0 and 1 are ALSA's own system/timer clients — always skip them.
CONNECTED=0
while IFS= read -r line; do
    if echo "$line" | grep -qE "^client [0-9]+:.*\[type=kernel\]"; then
        CLIENT_NUM=$(echo "$line" | grep -oE "^client [0-9]+" | awk '{print $2}')
        CLIENT_NAME=$(echo "$line" | sed "s/.*'\(.*\)'.*/\1/")
        if [ "$CLIENT_NUM" -gt 1 ] 2>/dev/null; then
            # Attempt connection; aconnect exits non-zero if already connected
            if aconnect "${CLIENT_NUM}:0" "${PD_CLIENT}:0" 2>/dev/null; then
                log "Connected: ${CLIENT_NAME} (${CLIENT_NUM}:0) -> PureData (${PD_CLIENT}:0)"
                CONNECTED=$((CONNECTED + 1))
            else
                log "Skipped (already connected or no port 0): ${CLIENT_NAME} (${CLIENT_NUM})"
            fi
        fi
    fi
done < <(aconnect -i 2>/dev/null)

if [ "$CONNECTED" -eq 0 ]; then
    log "No new USB MIDI devices found to connect"
fi

log "setup-usb-midi.sh complete ($CONNECTED new connection(s))"
exit 0
