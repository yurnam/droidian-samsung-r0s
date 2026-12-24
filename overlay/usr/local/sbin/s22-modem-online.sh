#!/bin/sh
# S22: after boot ofono's /ril_0 must be Online, and ofono2mm (the ModemManager replacement) must see the SIM.
# v3 (2026-12-15 18:25): does NOT activate the ofono data context anymore (NetworkManager does that via ofono2mm,
#   profile "Internet", provider APN). ofono2mm reads SimManager props once; if they were read before the SIM was
#   ready ("KeyError: PinRequired") it stays in state "failed" -> Settings show mobile data off. Then restart ModemManager.
# Revert: systemctl disable s22-modem-online; rm /etc/systemd/system/s22-modem-online.service /usr/local/sbin/s22-modem-online.sh
O="dbus-send --system --print-reply --dest=org.ofono"
prop() { $O /ril_0 org.ofono.Modem.GetProperties 2>/dev/null | grep -A1 "\"$1\"" | tail -1; }
i=0
while [ $i -lt 300 ]; do
  if prop Powered | grep -q true; then
    prop Online | grep -q true || { $O /ril_0 org.ofono.Modem.SetProperty string:Online variant:boolean:true >/dev/null 2>&1 && echo "modem set Online (~$i s)"; }
    if prop Online | grep -q true && $O /ril_0 org.ofono.SimManager.GetProperties 2>/dev/null | grep -q '"PinRequired"'; then
      break
    fi
  fi
  sleep 5; i=$((i+5))
done
[ $i -ge 300 ] && { echo "modem/SIM not ready after 300 s"; exit 1; }
sleep 10
st=$(mmcli -m any 2>/dev/null | sed -n 's/.*  state: //p' | sed 's/\x1b\[[0-9;]*m//g' | head -1)
echo "ModemManager(ofono2mm) state: $st"
case "$st" in
  failed|"") echo "restarting ModemManager (ofono2mm)"; systemctl restart ModemManager; sleep 15
             echo "state now: $(mmcli -m any 2>/dev/null | sed -n 's/.*  state: //p' | sed 's/\x1b\[[0-9;]*m//g' | head -1)";;
esac
nmcli radio wwan on 2>/dev/null
exit 0
