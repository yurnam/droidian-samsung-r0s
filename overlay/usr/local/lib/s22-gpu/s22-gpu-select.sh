#!/bin/sh
# S22 GPU mode selector for phosh.service (ExecStartPre=+, runs as root).
# Writes /run/s22-gpu/phosh.env with either the GPU (hwcomposer + Samsung GLES) or the pixman env.
# Fallback to pixman when: /etc/s22-gpu/force-pixman exists, composer not running after 40 s,
# or phoc crashed >= 2 times in a row (counter reset by s22-gpu-ok.sh 25 s after a good start).
G=/var/lib/s22-efs/gpu
RUN=/run/s22-gpu
CNT=$G/failcount
mkdir -p $RUN
A() { lxc-attach -n android -- /system/bin/env PATH=/system/bin:/system/xbin:/vendor/bin /system/bin/sh -c "$1" </dev/null 2>/dev/null; }
n=$(cat $CNT 2>/dev/null || echo 0)
mode=gpu; reason=""
[ -e /etc/s22-gpu/force-pixman ] && { mode=pixman; reason="force-pixman flag"; }
[ "$mode" = gpu ] && [ "$n" -ge 2 ] && { mode=pixman; reason="phoc failed $n times"; }
if [ "$mode" = gpu ]; then
  i=0
  while [ $i -lt 40 ]; do
    [ "$(A 'getprop init.svc.vendor.hwcomposer-2-4')" = running ] && break
    [ $i -eq 10 ] && A 'setprop ctl.start vendor.hwcomposer-2-4'
    sleep 1; i=$((i+1))
  done
  [ "$(A 'getprop init.svc.vendor.hwcomposer-2-4')" = running ] || { mode=pixman; reason="composer not running"; }
fi
if [ "$mode" = gpu ]; then
  echo $((n+1)) > $CNT
  cp $G/phosh-gpu.env $RUN/phosh.env; systemd-run --unit=s22-gpu-ok-$$ --collect --on-active=40 /usr/local/lib/s22-gpu/s22-gpu-ok.sh >/dev/null 2>&1
else
  # composer holds the DRM master; pixman/drm needs it stopped
  A 'setprop ctl.stop vendor.hwcomposer-2-4' >/dev/null; sleep 1
  cp $G/phosh-pixman.env $RUN/phosh.env
fi
echo "$mode" > $RUN/mode
logger -t s22-gpu "mode=$mode reason=$reason failcount=$(cat $CNT 2>/dev/null)"
exit 0
