#!/bin/sh
# S22: the two CS35L41 speaker amps need their speaker-protection DSP firmware loaded (cs35l40-*-dsp1-spk-prot.wmfw).
# After a fresh boot the DSP is flagged "DSP Booted=on" but no firmware is loaded ("Timeout waiting for DSP to set mbox cmd")
# -> routing/PCM/HAL all look fine but the speaker is silent. Loading happens when, DURING playback, DSP Booted is set off and
# DSP1 Preload Switch is toggled off/on. Idempotent: does nothing if the firmware already runs in this boot.
# Revert: remove the call in /usr/local/sbin/s22-audio-hal.sh and rm /usr/local/sbin/s22-amp-dsp.sh
U=32011
R="runuser -u droidian -- env XDG_RUNTIME_DIR=/run/user/$U DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$U/bus"
loaded() { [ "$(journalctl -k -b --no-pager -o cat 2>/dev/null | grep -aE 'cs35l41 5-004[01]: DSP1: Execution started' | sort -u | wc -l)" -ge 2 ]; }
loaded && { echo "amp DSP already loaded"; exit 0; }
t=1
while [ $t -le 4 ]; do
  ( head -c 1920000 /dev/zero | $R timeout 15 paplay --raw --rate=48000 --channels=2 --format=s16le --device=sink.primary-out ) &
  sleep 3
  for s in Left Right; do amixer -c 0 -q cset name="$s DSP Booted" off; amixer -c 0 -q cset name="$s DSP1 Preload Switch" off; done
  sleep 1
  for s in Left Right; do amixer -c 0 -q cset name="$s DSP1 Preload Switch" on; done
  sleep 3; wait
  loaded && { echo "amp DSP firmware loaded (try $t)"; exit 0; }
  t=$((t+1))
done
echo "amp DSP firmware NOT loaded"; exit 1
