# Bluetooth

Bluetooth is currently **disabled**.

Opening a Bluetooth socket on this Samsung 5.10 kernel under Halium hit
`BUG_ON(!sock->sk)` in `bt_sock_create()` (`net/bluetooth/af_bluetooth.c`),
because the protocol create callback returned success without a socket. The
`halium-13` kernel branch contains a workaround that returns
`-EPROTONOSUPPORT` instead of crashing.

Until Bluetooth is re-tested with that kernel, the V7c initramfs masks
`bluebinder.service`, `bluetooth.service` and `dbus-org.bluez.service` on every
boot (`initramfs/overlay/scripts/init-bottom/v7b-bt-off`, `v7c-fix`).
