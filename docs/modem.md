# Modem, SIM, mobile data

The S22 uses Samsung's RIL inside the Halium container. Droidian talks to it
through oFono (binder plugin) and `ofono2mm` for ModemManager.

## SIM not detected

With the oFono binder plugin using `radioInterface` 1.5, the Samsung RIL
reported `num_apps=0` and no SIM was recognised. Setting

```ini
# /etc/ofono/binder.conf
radioInterface=1.0
```

(1.4 or lower) fixes SIM detection.

## EFS

The SIM was only recognised with the EFS data available to the Android
container. `s22-efs.service` ("Bind working copy of real efs to
/mnt/vendor/efs for the Android container", script
`/usr/local/sbin/s22-efs-bind.sh`) provides the EFS content to the container;
`sec_efs` is mounted as on stock. The real `efs` partition is not written
directly.

**Always keep an offline backup of `efs` / `sec_efs`.**

The working copy `/var/lib/s22-efs/efs` has to be created from your own `efs`
partition (for example by copying the mounted partition contents, or from a
backup image). It is device-specific and is not part of this repository.
`sec_efs` is mounted read-write by Android init itself at `/efs`, as on stock;
for this the `/efs` entry in the Android rootfs image is a mount point.

## Modem online after boot

`s22-modem-online.service` / `s22-modem-online.sh` wait for the ofono modem
`/ril_0` to be powered, set it online, wait until the SIM properties are
readable, and restart ModemManager (ofono2mm) if it went to state `failed`
because it read the SIM state too early. Mobile data itself is connected by
NetworkManager through ofono2mm; configure the APN of your provider in the
Settings.

## Mobile data

Mobile data works once the SIM is detected and an APN profile for your provider
is configured in the settings (NetworkManager). Automatic reconnect after
reboot still needs checking.

Calls connect, but in-call audio is not fully working (see [audio.md](audio.md)).
