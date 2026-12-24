#!/bin/sh
# Releases Samsung gpsd in the Halium container: gpsd waits for service.bootanim.exit=1,
# which normally the boot animation sets and Halium never does.
GP="lxc-attach -n android -- /system/bin/getprop"
i=0
while [ $i -lt 120 ]; do
  [ "$($GP sys.boot_completed 2>/dev/null)" = "1" ] && break
  sleep 2; i=$((i+2))
done
OLD=$($GP service.bootanim.exit 2>/dev/null)
echo "boot_completed after ~${i}s, bootanim.exit was '$OLD'"
lxc-attach -n android -- /system/bin/setprop service.bootanim.exit 1 || exit 1
echo "bootanim.exit now '$($GP service.bootanim.exit)'"
# geoclue may have bound the GNSS HAL before gpsd was ready: restart it only if we changed the prop
if [ "$OLD" != "1" ] && systemctl -q is-active geoclue; then
  sleep 5; systemctl try-restart --no-block geoclue && echo "geoclue restart queued"
fi
exit 0
