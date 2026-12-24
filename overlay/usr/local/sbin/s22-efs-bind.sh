#!/bin/sh
# Bind working copy of real efs (sda1) content over /mnt/vendor/efs before the Android container starts.
# sec_efs (sda2) is mounted by Android init itself at /efs (-> /mnt/vendor/sec_efs, empty mountpoint) as on stock.
set -e
mkdir -p /mnt/vendor/efs /mnt/vendor/sec_efs
mountpoint -q /mnt/vendor/efs || mount --bind /var/lib/s22-efs/efs /mnt/vendor/efs
