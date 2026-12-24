#!/bin/sh
# reset crash counter only if the current phoc has been running >= 30 s (started 40 s after a GPU start via systemd-run)
p=$(pgrep -x phoc | head -1)
if [ "$(cat /run/s22-gpu/mode 2>/dev/null)" = gpu ] && [ -n "$p" ] && [ "$(ps -o etimes= -p $p | tr -d ' ')" -ge 30 ]; then echo 0 > /var/lib/s22-efs/gpu/failcount; logger -t s22-gpu "phoc $p alive >=30s, failcount reset"; fi
