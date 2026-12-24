#!/bin/sh
# S22 audio: Samsung audio HAL is 32-bit only (vendor/lib/hw/audio.primary.s5e9925.so).
# 64-bit pulseaudio-modules-droid therefore talks to it over binder via audio.hidl_compat.
# 2026-12-15 v3 (GPU worker): ROOT CAUSE of "no sound after boot": under systemd the PATH has no /system/bin,
#   so "setsid" inside lxc-attach sh was not found and the HAL never started (script still printed "started").
#   Now: explicit PATH for every lxc-attach, success = HAL process really alive (lshal keeps stale entries),
#   retries with timeout, pulseaudio restarted if it started before the HAL, ports set to speaker/builtin mic.
#   Older versions: /var/lib/s22-efs/gpu/backup/s22-audio-hal.sh.orig (v1)
AT() { lxc-attach -n android -- /system/bin/env PATH=/system/bin:/system/xbin:/vendor/bin /system/bin/sh -c "$1" </dev/null; }
alive() { [ -n "$(AT '/system/bin/pidof android.hardware.audio.service' 2>/dev/null)" ]; }
i=0; while [ $i -lt 180 ]; do [ "$(AT 'getprop sys.boot_completed' 2>/dev/null)" = "1" ] && break; sleep 2; i=$((i+2)); done
T=/android/vendor/lib64/hw/audio.primary.default.so
grep -q " $T " /proc/mounts && [ "$(stat -c %s $T)" != "$(stat -c %s /android/system/lib64/hw/audio.hidl_compat.default.so)" ] && true
grep -q " $T " /proc/mounts || mount --bind /android/system/lib64/hw/audio.hidl_compat.default.so $T
try=1; ok=0
while [ $try -le 10 ]; do
  alive || { AT 'setsid /vendor/bin/hw/android.hardware.audio.service </dev/null >/dev/null 2>&1 &'; echo "audio HAL start issued (try $try)"; }
  sleep 4
  if alive; then
    j=0; while [ $j -lt 15 ]; do AT '/system/bin/lshal 2>/dev/null' | grep -q "audio@6.0::IDevicesFactory/default" && { ok=1; break; }; sleep 1; j=$((j+1)); done
  fi
  [ $ok = 1 ] && alive && { echo "HAL alive and registered (try $try)"; break; }
  ok=0; echo "HAL not alive/registered after try $try"; try=$((try+1)); sleep 3
done
[ $ok = 1 ] || { echo "HAL FAILED"; exit 1; }
U=32011
k=0; while [ ! -S /run/user/$U/bus ] && [ $k -lt 60 ]; do sleep 2; k=$((k+2)); done
R="runuser -u droidian -- env XDG_RUNTIME_DIR=/run/user/$U DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$U/bus"
has_sinks() { $R timeout 5 pactl list short sinks 2>/dev/null | grep -q primary-out; }
sleep 5
if ! has_sinks; then
  $R systemctl --user reset-failed pulseaudio.service pulseaudio.socket
  $R timeout 60 systemctl --user restart pulseaudio.socket pulseaudio.service && echo "pulseaudio restarted"
  pkill -u $U -x callaudiod 2>/dev/null
fi
k=0; while [ $k -lt 30 ]; do has_sinks && break; sleep 1; k=$((k+1)); done
has_sinks || { echo "pulseaudio has no sinks"; exit 1; }
$R pactl set-sink-port sink.primary-out output-speaker 2>/dev/null
$R pactl set-source-port source.primary-in input-builtin_mic 2>/dev/null
/usr/local/sbin/s22-amp-dsp.sh || echo "WARN: amp DSP not loaded"
echo "audio OK, ports set (speaker/builtin_mic)"
exit 0
