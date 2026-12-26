#!/bin/sh
# absturz.sh - sammelt Hinweise auf einen Neustart von btstack. Nur lesen.
# Wireless CarPlay MHI2 (K3346). Aendert nichts am Geraet.
set -u
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
LOG=${LOG:-/tmp/wcp_absturz.log}
T=${T:-/tmp/wcp_a}
say() { echo "$@"; echo "$@" >> "$LOG" 2>/dev/null; }
leise() { echo "$@" >> "$LOG" 2>/dev/null; }
have() { command -v "$1" >/dev/null 2>&1; }
X='[0-9A-Fa-f]'
MACRE="$X$X:$X$X:$X$X:$X$X:$X$X:$X$X"
HEXRE="$X$X$X$X$X$X$X$X$X$X$X$X$X*"
maske() {
    sed -e "s/$MACRE/xx:xx:xx:xx:xx:xx/g" -e "s/$HEXRE/<hex>/g" \
        -e 's/name=[^ ]*/name=<name>/g' -e 's/[Nn]ame[ :=].*/name <ausgelassen>/' \
        -e 's/SSID[ =:].*/SSID <ausgelassen>/' -e 's/[Pp]assphrase.*/passphrase <ausgelassen>/' \
        -e 's/+[0-9][0-9 ]*[0-9]/<nummer>/g' "$@"
}
: > "$LOG" 2>/dev/null
mkdir -p "$T" 2>/dev/null
say "=== Wireless CarPlay MHI2 - Absturzhinweise sammeln (nur lesen) ==="
say ""
say "--- 1. btstack-Prozess ---"
if have pidin; then
    pidin arg > "$T/p.txt" 2>&1
    while IFS= read -r z; do case "$z" in *btstack*) say "    $z" ;; esac; done < "$T/p.txt"
    pidin -p btstack -F "%a %b %N %J %B" > "$T/p2.txt" 2>&1
    N=0; while IFS= read -r z; do N=$((N+1)); [ "$N" -le 40 ] && leise "    $z"; done < "$T/p2.txt"
    say "    (Threadliste: $N Zeilen, die ersten 40 im Protokoll)"
fi
say ""
say "--- 1b. Programme, die Abstuerze behandeln oder btstack starten ---"
if have pidin; then
    while IFS= read -r z; do
        case "$z" in *dumper*|*core*|*watchdog*|*launcher*|*procman*|*supervis*|*monitor*|*lifecycle*|*startup*|*slogger*|*btstack*) say "    $z" ;; esac
    done < "$T/p.txt"
fi
for f in /usr/sbin/dumper /sbin/dumper /proc/boot/dumper /mnt/app/armle/usr/sbin/dumper /mnt/app/armle/sbin/dumper; do [ -e "$f" ] && say "    vorhanden: $f"; done
[ -e /proc/dumper ] && say "    vorhanden: /proc/dumper (ein Abbildschreiber ist angemeldet)"
say ""
say "--- 1c. Suche nach Speicherabbildern (Namen, Groessen, Zeit; kann eine Minute dauern) ---"
if have find; then
    for w in /var /tmp /ramdisk /mnt/persist /mnt/system /mnt/app/var /mnt/app/root /mnt/efs-persist /mnt/efs-system /mnt/efs-extended /fs/sda0; do
        [ -d "$w" ] || continue
        find "$w" \( -name '*.core' -o -name 'core.*' -o -name '*btstack*' -o -name '*.dmp' -o -name '*dump*' \) -print 2>/dev/null > "$T/f.txt"
        N=0
        while IFS= read -r z; do
            N=$((N+1)); [ "$N" -le 30 ] || continue
            case "$z" in */mod/wcp/*) continue ;; esac
            ls -ld "$z" 2>/dev/null > "$T/f1.txt"; IFS= read -r y < "$T/f1.txt"; say "    $y"
        done < "$T/f.txt"
    done
    say "(Ende der Suche)"
fi
say ""
say "--- 2. Systemprotokoll: Zeilen zu btstack, Abstuerzen und dem Eingriff ---"
if have sloginfo; then
    sloginfo 2>/dev/null > "$T/s.txt"
    N=0; while IFS= read -r z; do N=$((N+1)); done < "$T/s.txt"
    say "Systemprotokoll: $N Zeilen gesamt"
    grep -i 'btstack\|dumper\|sigsegv\|sigbus\|sigabrt\|sigill\|signal\|terminat\|crash\|core\|fault\|cp-graft\|died\|exit\|restart\|respawn' "$T/s.txt" > "$T/s2.txt" 2>/dev/null
    maske "$T/s2.txt" > "$T/s3.txt"
    N=0; while IFS= read -r z; do N=$((N+1)); done < "$T/s3.txt"
    AB=1; [ "$N" -gt 400 ] && AB=$((N-399))
    say "Treffer: $N Zeilen (die letzten 400 stehen im Protokoll auf der Karte)"
    sed -n "$AB,\$p" "$T/s3.txt" | while IFS= read -r z; do leise "    $z"; done
    grep 'cp-graft' "$T/s3.txt" | while IFS= read -r z; do echo "    $z"; done
else
    say "sloginfo fehlt"
fi
say ""
say "--- 3. Speicherabbilder (nur Namen und Groessen) ---"
for d in /var/dumps /var/log /tmp /dev/shmem /mnt/persist /mnt/persist/dumps /mnt/persist/var /mnt/app/var /ramdisk /ramdisk/var /fs/sda0 /mnt/system/var; do
    [ -d "$d" ] || continue
    ls -l "$d" 2>/dev/null > "$T/l.txt"
    while IFS= read -r z; do
        case "$z" in *core*|*dump*|*btstack*|*.kev*|*crash*) say "    $d: $z" ;; esac
    done < "$T/l.txt"
done
say "(Ende der Liste; leer heisst: nichts gefunden)"
rm -f "$T"/* 2>/dev/null; rmdir "$T" 2>/dev/null
say ""
say "=== Ende. Am Geraet wurde nichts geaendert. ==="
exit 0
