#!/bin/sh
# M.I.B. bis V3.7.1 startet /mod/command.sh ("Run individual script"), neuere
# Versionen /mod/custom.sh ("Run Custom Script"). Diese Datei leitet nur weiter.
# Beim Installieren von M.I.B. selbst wird sie eingelesen; dann tut sie nichts.
case ${0##*/} in
    command.sh)
        case $0 in */*) D=${0%/*} ;; *) D=. ;; esac
        exec /bin/sh "$D/custom.sh" ${1+"$@"}
        ;;
esac
