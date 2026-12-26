#!/bin/sh
# Nur geraeteeigene AP-Einstellungen lesen und sicher speichern; kein Daemonstart.
set -u
umask 077
H=${H:-/mnt/app/root/hooks}
[ -r "$H/carplay.env" ] || exit 78
. "$H/carplay.env"
unset LD_PRELOAD
case "$#" in
    0) ;;
    2) [ "$1" = --output ] || exit 78; CP_ENV_FILE=$2 ;;
    *) exit 78 ;;
esac
D=${CP_ENV_FILE%/*}
[ -d "$D" ] || mkdir -p "$D" || exit 1
chmod 700 "$D" || exit 1
[ ! -L "$CP_ENV_FILE" ] || exit 1
U=${CP_UAPUTL:-/mnt/app/armle/sbin/uaputl}
C=${CP_UAPUTL_CFG:-/tmp/uaputl.cfg}
[ -r "$C" ] || exit 75
# MHI2 kann Channel=0 speichern. Wie im erfolgreichen Stufe-2d-Lauf nur
# die private Lesekopie auf den tatsaechlichen Kanal setzen, nie den AP aendern.
F=$D/.uaputl.$$.cfg
O=$D/.uaputl.$$.out
E=$D/.autoconf.$$.err
for p in "$F" "$O" "$E"; do [ ! -e "$p" ] && [ ! -L "$p" ] || exit 78; done
P=
aufraeumen() {
    if [ -n "$P" ]; then kill -9 "$P" 2>/dev/null; wait "$P" 2>/dev/null; fi
    rm -f "$F" "$O" "$E"
}
trap 'aufraeumen' 0
trap 'exit 1' 1 2 15
cp "$C" "$F" && chmod 600 "$F" || exit 78
KAN=
while IFS= read -r z; do
    # ohne printf/tr (am Geraet nicht belegt): Wert bis zum Komma, nur Ziffern behalten
    case "$z" in
        *'#'*Channel*) ;;
        *Channel*=*)
            _v=${z#*=}; _v=${_v%%,*}; KAN=
            while [ -n "$_v" ]; do
                _c=${_v%"${_v#?}"}; _v=${_v#?}
                case "$_c" in [0-9]) KAN=$KAN$_c ;; esac
            done ;;
    esac
done < "$F"
if [ "$KAN" = 0 ]; then
    "$U" -i uap0 sys_cfg_channel > "$O" 2>/dev/null &
    P=$!; n=0
    while kill -0 "$P" 2>/dev/null && [ "$n" -lt 8 ]; do sleep 1; n=$((n+1)); done
    if kill -0 "$P" 2>/dev/null; then exit 75; fi
    wait "$P"; rc=$?; P=
    [ "$rc" = 0 ] || exit 75
    KAN=
    while IFS= read -r z; do case "$z" in Channel\ =\ *) KAN=${z#Channel = }; KAN=${KAN%%[!0-9]*} ;; esac; done < "$O"
    case "$KAN" in [1-9]|1[0-3]) ;; *) exit 75 ;; esac
    # echte Tabulatoren in den Klammern (sed kennt hier kein \t)
    sed "s/^\([ 	]*Channel[ 	]*=[ 	]*\)0/\1$KAN/" "$F" > "$O" && cat "$O" > "$F" || exit 78
fi
"$H/wireless_autoconf" --output "$CP_ENV_FILE" --uaputl "$U" --uaputl-cfg "$F" \
    > "$E" 2>&1
rc=$?
[ "$rc" = 0 ] || { echo "Geraetekonfiguration noch nicht bereit (Code $rc)" >&2; exit "$rc"; }
chmod 600 "$CP_ENV_FILE" || exit 1
echo 'Geraetekonfiguration gespeichert; Inhalt wird nicht ausgegeben; kein Dienst gestartet'
