# Rootfs overlay

Configuration that the port applies to the Droidian rootfs.

| File | Purpose |
|---|---|
| `etc/ofono/binder.conf` | use radio interface 1.0 so the SIM is detected (see docs/modem.md) |

## Not yet included

The development device was offline while this repository was prepared, so the
following files that live on the device could not be copied yet. They should be
added (after a privacy review) before publishing a release:

| On device | Purpose |
|---|---|
| `/etc/systemd/system/s22-gnss-bootanim.service` | sets `service.bootanim.exit=1` for GPS |
| `/etc/systemd/system/s22-efs.service`, `/usr/local/sbin/s22-efs-bind.sh` | EFS working copy for the Android container |
| `/etc/systemd/system/s22-audio-hal.service` and its helper layer | audio |
| `/vendor/etc/init/vndservicemanager.rc` (droid vendor overlay) | loads `libnosecctx.so` |
| `/usr/local/lib/s22-gpu/s22-gpu-select.sh`, `s22-gpu-ok.sh`, phosh drop-ins, `/etc/s22-gpu/` | GPU / software rendering selection |
| `/var/lib/s22-efs/README-gnss`, `README-audio` | notes (documentation only) |

Do **not** copy EFS backups, `/var/lib/s22-efs` data files, SSH keys, VPN
configurations or other personal setup from the device.
