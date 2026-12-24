#!/bin/sh
# Install the rootfs overlay on the phone (run as root ON THE PHONE).
# Copies overlay/ to / and enables the port services. Helper libraries and the
# patched libhybris linker must be installed separately, see overlay/README.md.
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
cp -a "$HERE/overlay/." /
[ -f /var/lib/s22-efs/gpu/failcount ] || { mkdir -p /var/lib/s22-efs/gpu; echo 0 > /var/lib/s22-efs/gpu/failcount; }
systemctl daemon-reload
systemctl enable android-odm.service s22-efs.service s22-modem-online.service s22-gnss-bootanim.service s22-audio-hal.service
systemctl --global enable s22-audio-ports.service
echo "overlay installed; reboot to apply"
