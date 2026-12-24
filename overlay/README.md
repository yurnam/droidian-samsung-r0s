# Rootfs overlay

Configuration that the port applies to the Droidian rootfs. Paths below
`overlay/` match the paths on the device. The files were copied read-only from
the development device.

| File | Purpose |
|---|---|
| `etc/systemd/system/android-odm.service` | mounts the dynamic `odm` partition before the Android container starts (fixes a VINTF odm symlink loop) |
| `etc/systemd/system/s22-efs.service`, `usr/local/sbin/s22-efs-bind.sh` | bind-mounts a working copy of the `efs` content (`/var/lib/s22-efs/efs`) on `/mnt/vendor/efs` for the Android container; see docs/modem.md |
| `etc/ofono/binder.conf` | radio interface 1.0 so the SIM is detected; see docs/modem.md |
| `etc/systemd/system/s22-modem-online.service`, `usr/local/sbin/s22-modem-online.sh` | sets the ofono modem online after boot and restarts ModemManager (ofono2mm) if it failed before the SIM was ready |
| `etc/systemd/system/s22-gnss-bootanim.service`, `usr/local/sbin/s22-gnss-bootanim.sh` | sets `service.bootanim.exit=1` so Samsung gpsd starts; see docs/gnss.md |
| `etc/systemd/system/s22-audio-hal.service`, `usr/local/sbin/s22-audio-hal.sh` | starts the 32-bit Samsung audio HAL in the container through `audio.hidl_compat`; see docs/audio.md |
| `usr/local/sbin/s22-amp-dsp.sh` | loads the speaker-protection DSP firmware of the CS35L41 amplifiers |
| `etc/systemd/user/s22-audio-ports.service`, `usr/local/bin/s22-audio-ports.sh` | keeps PulseAudio on speaker / built-in mic (the S22 has no headset jack) |
| `etc/pulse/arm_droid_card_custom.pa` | loads `module-droid-card` with `use_legacy_stream_set_parameters=true` (microphone) |
| `usr/lib/droid-vendor-overlay/etc/init/vndservicemanager.rc` | starts `vndservicemanager` with `libnosecctx.so` preloaded; see docs/vndservicemanager.md |
| `usr/lib/droid-vendor-overlay/etc/init/android.hardware.graphics.composer@2.4-service.rc` | keeps the Samsung composer enabled for the hwcomposer backend |
| `etc/systemd/system/s22-gpu-select.service`, `usr/local/lib/s22-gpu/s22-gpu-select.sh`, `s22-gpu-ok.sh` | chooses GPU (hwcomposer) or software rendering (pixman) for Phosh; see docs/gpu.md |
| `etc/systemd/system/phosh.service.d/20-wlroots-hwc-env.conf`, `40-droid-wait.conf` | Phosh drop-ins for the renderer selection |
| `var/lib/s22-efs/gpu/phosh-gpu.env`, `phosh-pixman.env` | environment for the GPU and the software rendering mode |

Not included (personal setup of the development device, not part of the port):
Pwnagotchi/Phonagotchi units and scripts, external USB WLAN stick rules,
GPS bridge for Pwnagotchi, power-key handling, web UI firewall rules.

Never copy EFS backups or the contents of `/var/lib/s22-efs/efs` and
`/var/lib/s22-efs/sec_efs` from any device.

## Installing

On the phone, as root, from a checkout of this repository:

```sh
cp -a overlay/. /
install -d /usr/local/lib/s22-gpu/linker /var/lib/s22-efs/gpu
install -m 0644 out/helpers/libs22-hybris-environ.so /usr/local/lib/s22-gpu/
install -m 0644 out/helpers/libnosecctx.so /usr/lib/droid-vendor-overlay/lib64/
scripts/patch-libhybris-linker.sh /usr/lib/aarch64-linux-gnu/libhybris/linker/q.so /usr/local/lib/s22-gpu/linker/q.so
echo 0 > /var/lib/s22-efs/gpu/failcount
systemctl daemon-reload
systemctl enable android-odm.service s22-efs.service s22-modem-online.service s22-gnss-bootanim.service s22-audio-hal.service
systemctl --global enable s22-audio-ports.service
```

`s22-gpu-select.service` is started by the Phosh drop-in and does not need to be
enabled.

EFS: `s22-efs.service` only starts if `/var/lib/s22-efs/efs` exists. Create this
working copy from **your own** `efs` partition backup (see docs/modem.md).

polkit: kernel 5.10 has no pidfd support for `polkit-agent-helper.socket`.
On the development device this was worked around with
`systemctl mask polkit-agent-helper.socket` and
`chmod 4755 /usr/lib/polkit-1/polkit-agent-helper-1` (a polkit package update
can reset the setuid bit).
