#!/bin/sh
# stufe2b.sh - Bestandsaufnahme fuer die Empfaengerseite. Nur lesen.
# Wireless CarPlay MHI2 (K3346). Aendert nichts am Geraet; Arbeitskopien in /tmp/wcp2.
set -u
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
SRC_DIR=${SRC_DIR:-.}
LOG=${LOG:-/tmp/wcp_stufe2b.log}
T=${T:-/tmp/wcp2}
LIBS=/mnt/app/eso/lib:/mnt/app/root/lib-target:/eso/lib:/mnt/app/usr/lib:/mnt/app/armle/lib:/mnt/app/armle/lib/dll:/mnt/app/armle/usr/lib
say() { echo "$@"; echo "$@" >> "$LOG" 2>/dev/null; }
leise() { echo "$@" >> "$LOG" 2>/dev/null; }
have() { command -v "$1" >/dev/null 2>&1; }
X='[0-9A-Fa-f]'
MACRE="$X$X:$X$X:$X$X:$X$X:$X$X:$X$X"
maske() { sed -e "s/$MACRE/xx:xx:xx:xx:xx:xx/g" -e 's/ssid .*/ssid <ausgelassen>/' -e 's/inet6 fe80::[0-9a-f:]*/inet6 fe80::<ausgelassen>/' "$@"; }
zeige() { maske "$1" | while IFS= read -r z; do say "    $z"; done; }
mit_grenze() {
    _s=$1; _o=$2; shift 2
    "$@" > "$_o" 2>&1 &
    _p=$!
    _i=0
    while [ "$_i" -lt "$_s" ]; do
        kill -0 "$_p" 2>/dev/null || { wait "$_p" 2>/dev/null; RC=$?; return 0; }
        sleep 1; _i=$((_i+1))
    done
    kill "$_p" 2>/dev/null; sleep 1; kill -9 "$_p" 2>/dev/null
    if [ -n "${NAME:-}" ] && have slay; then slay -f "$NAME" >/dev/null 2>&1; fi
    RC=124
    return 1
}
ende() { rm -f "$T"/* 2>/dev/null; rmdir "$T" 2>/dev/null; say ""; say "=== Ende. Am Geraet wurde nichts geaendert. ==="; exit "$1"; }
: > "$LOG" 2>/dev/null
rm -f "$T"/* 2>/dev/null; mkdir -p "$T" 2>/dev/null
say "=== Wireless CarPlay MHI2 - Stufe 2b: Bestandsaufnahme Empfaengerseite (nur lesen) ==="
say ""
say "--- 1. Bibliotheken fuer den Hook ---"
for n in libbacktrace.so.1 libz.so.2 libsocket.so.3 libm.so.2 libc.so.3 libdns_sd.so.1; do
    F=""
    for d in /proc/boot /lib /usr/lib /lib/dll /mnt/app/eso/lib /mnt/app/armle/lib /mnt/app/armle/usr/lib /mnt/app/armle/lib/dll /mnt/app/usr/lib /mnt/app/root/lib-target; do
        [ -e "$d/$n" ] && F="$F $d"
    done
    if [ -n "$F" ]; then say "    $n:$F"; else say "    $n: NICHT GEFUNDEN"; fi
done
if [ -f "$SRC_DIR/libcarplay_hook.so" ] && have ldd; then
    cp "$SRC_DIR/libcarplay_hook.so" "$T/wcp2_hook.so" && chmod 755 "$T/wcp2_hook.so"
    if NAME=wcp2_hook.so LD_LIBRARY_PATH="$LIBS" mit_grenze 10 "$T/ldd.txt" ldd "$T/wcp2_hook.so"; then
        say "Ladeprobe des Hooks (ldd, Rueckgabe $RC):"; zeige "$T/ldd.txt"
    else
        say "Ladeprobe des Hooks: Zeitgrenze"
    fi
    DM=/mnt/app/eso/bin/apps/dio_manager
    if [ -f "$DM" ]; then
        cp "$DM" "$T/wcp2_dio" && chmod 755 "$T/wcp2_dio"
        if NAME=wcp2_dio LD_LIBRARY_PATH="$LIBS" mit_grenze 10 "$T/ldd2.txt" ldd "$T/wcp2_dio"; then
            say "Bibliotheken von dio_manager (ldd, Rueckgabe $RC):"; zeige "$T/ldd2.txt"
        else
            say "ldd an dio_manager: Zeitgrenze"
        fi
    fi
else
    say "Hook nicht auf der Karte oder ldd fehlt - Ladeprobe ausgelassen"
fi
say ""
say "--- 2. Netzregeln (pf), wie sie gerade gelten ---"
if have pfctl; then
    for a in -sr -sn -sA; do
        mit_grenze 10 "$T/pf.txt" pfctl $a
        N=0; while IFS= read -r z; do N=$((N+1)); done < "$T/pf.txt"
        say "pfctl $a: $N Zeilen (vollstaendig im Protokoll)"
        maske "$T/pf.txt" | while IFS= read -r z; do leise "    $z"; done
    done
    mit_grenze 10 "$T/pf.txt" pfctl -a wlan_data -sr
    say "pfctl -a wlan_data -sr:"; maske "$T/pf.txt" | while IFS= read -r z; do leise "    $z"; done
else
    say "pfctl fehlt"
fi
ls -l /mnt/system/etc/pf*.conf /etc/pf*.conf > "$T/l.txt" 2>&1; zeige "$T/l.txt"
say ""
say "--- 3. Prozesse und Sperren ---"
if have pidin; then
    pidin arg > "$T/p.txt" 2>&1
    while IFS= read -r z; do
        case "$z" in *mdnsd*|*dio_manager*|*smartphone_integrator*|*mm-ipod*|*dnsmasq*|*connectionmanager*|*btstack*|*displaymanager*) say "    $z" ;; esac
    done < "$T/p.txt"
fi
for f in /var/run/mdnsd /var/run/mdnsd/mdnsd /var/run/mdnsd.pid /ramdisk/var/run /mnt/app/root /mnt/app/root/hooks /mnt/persist/carplay /etc/eso/production/dio_manager.json /etc/eso/production/framework.json /mnt/app/armle/usr/sbin/mdnsd /tmp/startupFinishedFlag; do
    if [ -e "$f" ]; then ls -ld "$f" > "$T/l.txt" 2>&1; IFS= read -r y < "$T/l.txt"; say "    da:    $y"; else say "    fehlt: $f"; fi
done
say ""
say "--- 4. Speicher ---"
if have df; then df -k /ramdisk /tmp /mnt/app /mnt/persist > "$T/d.txt" 2>&1; zeige "$T/d.txt"; fi
say ""
say "--- 5. Zugangspunkt ---"
if have ifconfig; then ifconfig uap0 > "$T/i.txt" 2>&1; zeige "$T/i.txt"; fi
if have netstat; then
    netstat -an > "$T/n.txt" 2>&1
    say "Lauschende Ports (Auswahl):"
    while IFS= read -r z; do case "$z" in *LISTEN*) case "$z" in *.5000\ *|*.5353\ *|*.7000\ *|*.57342\ *|*.57343\ *|*.19811\ *|*.5001\ *) say "    $z" ;; esac ;; esac; done < "$T/n.txt"
fi
ende 0
