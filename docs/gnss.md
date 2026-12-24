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

The exact unit file installed on the development device could not be copied
while preparing this repository (device offline); see `overlay/README.md`.
