# GNSS / GPS

Samsung's GNSS stack on the S22 (`vendor.samsung.hardware.gnss@2.1`, Samsung
`gpsd`, `/dev/gnss_ipc`) waits for the Android property
`service.bootanim.exit=1` before it starts serving locations. Stock Android sets
this property when the boot animation ends. Halium has no boot animation, so
the property is never set and GPS stays silent.

## Fix

`s22-gnss-bootanim.service` runs after `lxc@android.service` and sets the
property inside the Android container on every boot:

```sh
lxc-attach -n android -- /system/bin/setprop service.bootanim.exit 1
```

With this, GPS was confirmed working outdoors (fix in the Maps app).

GPS clients on Droidian use the Android GNSS HAL (`android.hardware.gnss@2.1::IGnss`)
via gbinder. ModemManager location (`mmcli --location-get`) did not deliver NMEA
on this device.

Files: `overlay/etc/systemd/system/s22-gnss-bootanim.service` and
`overlay/usr/local/sbin/s22-gnss-bootanim.sh`. The script waits (up to 120 s)
for `sys.boot_completed=1` in the container, sets the property, and restarts
geoclue if the property was not already set.
