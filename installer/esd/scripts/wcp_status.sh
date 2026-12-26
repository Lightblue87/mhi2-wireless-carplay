#!/bin/sh
# Wireless CarPlay (MHI2 K3346): Status aus dem M.I.B.-Menue
trap '' 2
export PATH=.:/proc/boot:/bin:/usr/bin:/usr/sbin:/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin
export LD_LIBRARY_PATH=/lib:/mnt/app/root/lib-target:/eso/lib:/mnt/app/usr/lib:/mnt/app/armle/lib:/mnt/app/armle/lib/dll:/mnt/app/armle/usr/lib
unset LD_PRELOAD
echo "Nicht mit Back abbrechen und die Karte nicht ziehen, bis unten FERTIG steht."
echo ""
S=/mnt/app/root/hmi-zusatz/menue/status.sh
[ -f "$S" ] || S=/net/mmx/fs/sda0/mod/wcp/stufe5/zusatz/menue/status.sh
if [ -f "$S" ]; then sh "$S"; else echo "status.sh fehlt"; fi
echo ""
echo "FERTIG - jetzt mit der Back-Taste zurueck."
trap 2
exit 0
