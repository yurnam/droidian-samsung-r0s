#!/bin/sh
# S22: the phone has no 3.5mm jack, but module-droid-card reports output-wired_headset/input-wired_headset as available
# and pulseaudio/callaudiod keep switching to them -> silence + "calliope_0: ASoC: no backend DAIs enabled".
# This user service forces speaker / builtin mic whenever the wired_headset ports become active (except during calls,
# where callaudiod may pick earpiece). Revert: systemctl --global disable s22-audio-ports; rm this file + /etc/systemd/user/s22-audio-ports.service
fix() {
  pactl list sinks 2>/dev/null | grep -q 'Active Port: output-wired_head' && pactl set-sink-port sink.primary-out output-speaker && echo "sink port -> speaker"
  pactl list sources 2>/dev/null | grep -q 'Active Port: input-wired_headset' && pactl set-source-port source.primary-in input-builtin_mic && echo "source port -> builtin_mic"
}
i=0; while ! pactl info >/dev/null 2>&1; do sleep 2; i=$((i+1)); [ $i -gt 90 ] && exit 1; done
fix
pactl subscribe 2>/dev/null | while read -r line; do
  case "$line" in *"on sink #"*|*"on source #"*|*"on card #"*|*"on server"*) fix ;; esac
done
exit 1
