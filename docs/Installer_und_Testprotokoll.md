# Installer für Wireless CarPlay auf MHI2 (K3346) – Stufenplan

> Dieses Dokument ist das chronologische Testprotokoll. Die folgenden Stufen beschreiben jeweils den damaligen Stand. Für die aktuelle Kartenstruktur, den Einbau und den Rückweg gilt die [SD-Karten-Anleitung](SD_KARTE.md). Die Voraussetzungen für ein neues Paket stehen unter [Paket erstellen](PAKET_ERSTELLEN.md).

Stand 25.12.2026. Dieser Ordner enthält bisher **nur Stufe 0**.

## Stufe 0: Zustandsprüfung (nur lesen)
- Dateien: `mod/custom.sh`, `mod/command.sh`, `mod/wcp/status.sh`, `mod/wcp/stock.lst`.
- `status.sh` ändert nichts am Gerät: keine Datei, kein Prozess, keine Einstellung. Es schreibt nur ein Protokoll nach `/tmp/wcp_status.log`; der Starter kopiert es auf die SD-Karte nach `mod/wcp/status_letzter_lauf.log`.
- Es gibt keine Geräteadressen, Seriennummern oder WLAN-Zugangsdaten aus (Zeilen damit werden ausgefiltert).
- Was es prüft: Softwarestand, vorhandene Werkzeuge, 13 Originaldateien gegen die Sicherung vom 24.12. (Größe und Prüfsumme aus `stock.lst`), Spuren früherer Eingriffe, HMI-Jars (Namen), Speicher, WLAN-Zustand (uap0, mlan0, Zugangspunkt an/aus, Kanal), laufende Prozesse, I2C-Geräte, iAP2-PPS-Ordner.
- Probelauf am Rechner gegen die Sicherung: läuft durch, 13 von 13 Dateien "gleich". Auf dem Gerät selbst ist es noch nie gelaufen.

### Ausführen
1. Den Ordner `mod` auf die M.I.B.-SD-Karte kopieren (Hauptverzeichnis). Achtung: Liegt dort schon eine eigene `mod/custom.sh` oder `mod/command.sh`, vorher sichern; sie würde überschrieben.
2. Am MMI: GEM → M.I.B. → Advanced Settings → "Run Custom Script" (ältere M.I.B.: "Run individual script").
3. Warten, bis "Fertig. Am Gerät wurde nichts geändert." erscheint. Das Skript nicht mit "Zurück" abbrechen, die Karte nicht ziehen.
4. Karte am Mac einstecken; das Protokoll liegt unter `mod/wcp/status_letzter_lauf.log`.

## Geplante weitere Stufen (noch nicht gebaut)
1. **Einbau mit Rückweg:** Die geänderten Programme (btstack, smartphone_integrator) werden am Rechner aus den Originalen der Sicherung erzeugt, nicht auf dem Gerät. Das Skript prüft vor jedem Tausch Größe und Prüfsumme des Originals, legt eine Kopie daneben (`.carplay-stock`) und auf der Karte ab und tauscht dann. Der Rückweg stellt aus diesen Kopien wieder her und prüft das Ergebnis gegen `stock.lst`.
2. **Start per Skript, ohne Autostart:** erster Funktionstest; nach einem Neustart läuft nichts mehr von selbst.
3. **Autostart über das HMI-Startskript** (`/mnt/app/eso/hmi/lsd/lsd.sh`, App-Partition) erst, wenn Stufe 2 funktioniert.

`werkzeug/posix_cksum.py` berechnet die Prüfsummen wie das `cksum` des Geräts (gegen das cksum des Rechners geprüft).

## Entscheidung Mirko (25.12.2026)
Wenn alles funktioniert, soll der Autostart später wie bei Luka über das Boot-Skript laufen (Weg C). Dafür gilt:
- Lukas Einhängestelle (`startup.sh &` in `boot.sh`) gibt es auf MHI2 nicht; dort steht `sh /etc/boot/startup.sh`. Die Stelle muss für MHI2 neu gewählt und an einer Kopie geprüft werden (einhängen, prüfen, Rückweg byte-gleich).
- `boot.sh` liegt auf der Systempartition. Ein Fehler dort kann das Hochfahren verhindern. Deshalb erst nach erfolgreichem Betrieb über Weg B und nur mit erprobtem Rückweg.

## Ergebnis Stufe 0 am Gerät (25.12.2026, Protokoll: ergebnisse/geraet/status_2026-12-25_stufe0.log)
- Skript lief auf dem MMX-Rechner, Softwarestand K3346, Rückgabe ohne Fehler.
- Werkzeuge im M.I.B.-Skript: cp, mv, rm, mkdir, chmod, ls, cat, sync, mount, df, sed, awk, grep, find, dirname, basename, tar, gzip, sleep, kill, slay, pidin, on, waitfor, ifconfig, pfctl, uaputl. **Es fehlen cksum, cmp, python, micropython.**
- Alle 13 Originaldateien haben die Größe aus der Sicherung. Die Prüfsummen konnten nicht verglichen werden (kein cksum). Für Stufe 1 braucht es ein eigenes kleines Prüfprogramm auf der Karte.
- Keine Spuren früherer CarPlay-Eingriffe (kein hooks-Ordner, kein rc.local, keine Sicherungskopien). In den HMI-Jars liegt M.I.B.s `NavActiveIgnore.jar`.
- Freier Platz: /mnt/app 280 MB, /mnt/persist 6,8 MB, **/mnt/system nur 504 KB**. Auf der Systempartition dürfen nur kleine Dateien liegen (die JSON-Datei hat 6,8 KB).
- WLAN: `uap0` ist als Zugangspunkt eingerichtet (<MMI-Adresse>), **sendet aber nicht** ("BSS status = stopped", Kanal 0). `mlan0` ist oben, ohne Netz. `/tmp/uaputl.cfg` ist vorhanden.
- Bei angestecktem iPhone laufen dio_manager, mm-ipod (Authentifizierungschip /dev/i2c8, Adresse 0x11) und mdnsd; `carplay0` ist oben. PPS unter /ramdisk/pps/iap2: device, location, nowplaying, telephony.

## Ergebnis Stufe 0b am Gerät (25.12.2026, Hotspot eingeschaltet; Protokoll: ergebnisse/geraet/status_2026-12-25_stufe0b.log)
- Das Prüfprogramm `wcp_sum` (für QNX gebaut, SHA-256) läuft auf dem Gerät.
- Alle 13 Originaldateien sind per SHA-256 gleich mit der Sicherung vom 24.12. Die am Rechner erzeugten Austauschdateien passen damit sicher zu diesem Gerät.
- Zugangspunkt bei eingeschaltetem Hotspot: "BSS status = started", Kanal 11 (2,4 GHz), Zweitkanal darunter. `uap0` behält <MMI-Adresse>.
- `wcp_sum` wird über `bauen_mhi2.sh` mitgebaut (Quelle `werkzeug/wcp_sum.c`, Ergebnis `qnx-dev/sources/port_mhi2/build/wcp_werkzeug/wcp_sum.qnx`, Kopie `mod/wcp/wcp_sum`).

## Stufe 1a: Trockenprobe für den Bluetooth-Test (vorbereitet 25.12.2026, noch nicht am Gerät gelaufen)
- Dateien auf der Karte: `mod/wcp/stufe1a.sh`, `stufe1a.lst`, `btstack.neu`, `wireless-daemon`, `wcp_sum`, Markierung `STUFE_1A` (leere Datei; ohne sie läuft die Zustandsprüfung).
- Erzeugt mit `werkzeug/baue_stufe1a.py`: `btstack.neu` ist Mirkos Original-btstack plus gebauter Blob (12 geänderte Bytes im Originalbereich, vom Skript kontrolliert).
- Tauscht nichts aus. Alles läuft in `/tmp/wcp` und wird am Ende gelöscht.
- Schritte: Original-btstack per SHA-256 prüfen; Dateien nach /tmp kopieren und prüfen; Ladeprobe mit `ldd` an Kopien mit eigenen Namen (erst an `wcp_sum`, dann am Original, dann am geänderten btstack); `wireless-daemon --probe-mfi` (liest das Zertifikat des Authentifizierungschips, meldet nur die Länge; wird bei angestecktem iPhone ausgelassen).
- Zeitgrenzen: 8 s je ldd, 20 s für den Dienst; danach wird der Prozess beendet (über den eigenen Namen `wcp_...`, nie ein Programm des Geräts).
- Probelauf am Rechner: Abläufe, Aufräumen und Zeitgrenze geprüft. Die eigentlichen Proben (ldd an ARM-Programmen, Chipzugriff) gehen nur am Gerät.
- Restrisiko: `ldd` startet das Programm über den Lader mit `LD_TLO=1`; der Lader soll dann nur die Bibliotheken auflisten. Ob das auf diesem Gerät so ist, zeigt die Vorprobe an `wcp_sum`; nur wenn sie eine Bibliotheksliste liefert, wird btstack geprobt.

## Ergebnis Stufe 1a am Gerät (25.12.2026, Protokoll: ergebnisse/geraet/stufe1a_2026-12-25.log)
- Original-btstack und beide Probedateien per SHA-256 bestätigt.
- **Ladeprobe bestanden:** Das Betriebssystem lädt das geänderte btstack mit seinem zusätzlichen Segment (neue Kopftabelle bei 0x519000) und löst dieselben 11 Bibliotheken auf wie beim Original. `ldd` arbeitet auf dem Gerät wie erwartet (Vorprobe an wcp_sum lieferte die Bibliotheksliste).
- **Authentifizierungschip erreichbar:** `wireless-daemon --probe-mfi` lief auf dem Gerät und las ein Zertifikat mit 908 Bytes über /dev/i2c8, Adresse 0x11 (Lukas Vorgaben passen unverändert).
- Nichts wurde geändert; /tmp/wcp wurde geleert.

## Stufe 1b: btstack tauschen, mit Rückweg (vorbereitet 25.12.2026, noch nicht am Gerät gelaufen)
- `mod/wcp/stufe1b.sh`, gesteuert über Markierungsdateien in `mod/wcp/`: `STUFE_1B_EINBAU` tauscht, `STUFE_1B_RUECKWEG` stellt zurück (hat Vorrang). Ohne Markierung läuft die Zustandsprüfung.
- Verändert genau eine Datei: `/mnt/app/eso/bin/apps/btstack`. Sicherungen: `btstack.wcp-stock` daneben, `mod/wcp/sicherung_geraet/btstack.stock` auf der Karte, dazu fest `mod/wcp/btstack.stock` (Original aus der Sicherung vom 24.12.).
- Ablauf Einbau: Zustand per SHA-256 feststellen (nur ORIGINAL wird getauscht); Platz prüfen; Original auf die Karte sichern und prüfen (schlägt das fehl: Abbruch ohne Änderung); Kopie daneben anlegen und prüfen; neue Datei unter anderem Namen ablegen und prüfen; umbenennen; Ergebnis prüfen; bei Fehler sofort zurück.
- Ablauf Rückweg: Quelle in dieser Reihenfolge, jeweils per SHA-256 geprüft: Kopie daneben, Kartensicherung, Kartenoriginal. Ergebnis wird geprüft.
- Wirksam jeweils erst nach einem Neustart des MMI.
- Am Rechner durchgespielt (Ersatzordner): Einbau, doppelter Einbau, Rückweg (byte-gleich), doppelter Rückweg, fremde Datei, schreibgeschützte Karte, beschädigte Kartendatei, Rückweg ohne Gerätekopie, Rückweg nur mit Kartenoriginal. Alle Fälle wie vorgesehen.
- Die Zustandsprüfung zeigt jetzt zusätzlich, ob btstack ORIGINAL oder GEAENDERT ist, und die Meldungen des Eingriffs im Systemprotokoll (Kennung cp-graft).
- Offen/Risiko: Wie sich das geänderte btstack im Betrieb verhält, ist unbekannt. Zwei Feldabstände der Bluetooth-Strukturen sind nur wahrscheinlich, nicht belegt. Stürzt es ab, fällt Bluetooth aus, bis der Rückweg gelaufen ist.

## Erster Versuch Stufe 1b am Gerät (25.12.2026, 10:18 Uhr): Abbruch durch Syntaxfehler, nichts geändert
- Meldung am Gerät: `stufe1b.sh[29]: syntax error: '(' unexpected`. Ursache: Die Funktion hieß `stop`; in der Shell des Geräts (ksh) ist `stop` ein eingebauter Alias. Das Skript brach beim Einlesen ab, bevor ein Befehl lief; btstack blieb unverändert.
- Behoben: Funktion heißt jetzt `abbruch`. Alle Funktionsnamen aller Skripte sind gegen die ksh-Aliasliste geprüft (autoload, functions, hash, history, integer, local, login, newgrp, nohup, r, stop, suspend, type): keine Überschneidung.
- Neu im Prüfablauf: Alle Skripte werden zusätzlich unter einer Korn-Shell (mksh) auf Syntax geprüft und die neun Fälle von Stufe 1b dort durchgespielt (alle wie vorgesehen). mksh kennt den Alias `stop` nicht; diese eine Falle fängt nur die Namensprüfung ab.

## Stufe 1b am Gerät eingebaut (25.12.2026, 10:22 Uhr)
- Zweiter Versuch mit dem korrigierten Skript: "btstack vorher: ORIGINAL", Sicherung auf der Karte und auf dem Gerät geprüft, "btstack nachher: GEAENDERT (geprueft)", "EINGEBAUT". Beleg: Foto des Bildschirms im Chat; Protokoll auf der Karte unter mod/wcp/stufe1b_einbau_letzter_lauf.log (noch ins Projekt zu kopieren).
- Nach dem Neustart des MMI meldet Mirko: Bluetooth funktioniert wie vorher.
- **Zustand des Geräts ab jetzt: btstack ist die geänderte Fassung.** Originale: `/mnt/app/eso/bin/apps/btstack.wcp-stock` auf dem Gerät, `mod/wcp/sicherung_geraet/btstack.stock` und `mod/wcp/btstack.stock` auf der Karte. Rückweg: Markierung `STUFE_1B_RUECKWEG`.
- Noch offen: Zustandsprüfung nach dem Neustart (läuft das geänderte btstack, Meldungen cp-graft im Systemprotokoll).

## Zustandsprüfung nach Einbau und Neustart (25.12.2026, ca. 11:45 Uhr; Protokoll: ergebnisse/geraet/status_2026-12-25_nach_einbau.log)
- btstack ist GEAENDERT und läuft; die anderen 12 Dateien sind unverändert.
- **Der Bluetooth-Eingriff hat sauber initialisiert** (Systemprotokoll, 12 s nach dem Start):
  `[cp-graft] init ok: rfcomm channel=4, iAP+CarPlay SDP records added, cmgr=1, EIR refresh rc=0`
  `[cp-graft] bridge waiting for daemon on 127.0.0.1:57342; rfcomm opens refused`
  Damit sind die 21 Stellen und 13 Bibliotheksaufrufe, die der Patcher im MHI2-btstack aufgelöst hat, zumindest für Anmeldung (RFCOMM-Kanal, zwei SDP-Einträge, Verbindungsverwaltung, EIR) richtig. Die Adressdatei /tmp/carplay_bdaddr wurde angelegt.
- Der Eingriff wartet auf den Dienst und weist Verbindungen ab, solange er fehlt (wie vorgesehen).
- Zugangspunkt: sendet, diesmal auf Kanal 1 (beim Lauf davor Kanal 11). Der Kanal wird also bei jedem Start neu gewählt ("Mode = ACS"). Für Wireless CarPlay ist das zu beachten: Apple verlangt, dass der Kanal während einer Sitzung nicht wechselt; Lukas Einrichtung liest den Kanal bei jedem Start neu.

## Stufe 1c: Dienststart per Skript (Entwurf vom 25.12.2026, noch NICHT auf der Karte, noch nicht freigegeben)

Dateien: `mod/wcp/stufe1c.sh`, Paket `paket/stufe1c/` (wireless-daemon, wireless_autoconf, stufe1c.lst). Starter `mod/custom.sh` kennt zwei neue Markierungen: `STUFE_1C_PRUEFUNG` (nur lesen) und `STUFE_1C_START` (Prüfung, dann Dienst auf Zeit; hat Vorrang).

### Was der Dienst (wireless-daemon) beim Start tut (aus dem Quelltext gelesen)
- Er lauscht auf 127.0.0.1:57342. Der Bluetooth-Eingriff verbindet sich alle 0,2 s dorthin, also sofort.
- Sobald der Eingriff verbunden ist: Prüfung des Zugangspunkts (`verify_wireless_ap`: Bluetooth-Adresse, uap0-Adresse, IP), dann **Apple-Kennzeichen** per `uaputl -i uap0 sys_cfg_custom_ie <Platz> ...` in einen freien Zusatzplatz. Entfernt wird es nur bei sauberem Ende; **der Dienst fängt kein SIGTERM ab**. Deshalb ruft das Skript nach dem Beenden `wireless-daemon --clear-ie` auf und vergleicht die Zusatzplätze vorher/nachher.
- Funkabstimmung (WMM) läuft standardmäßig mit, ist im Skript abgeschaltet (`CP_WIFI_WMM_TUNE=0`). Sendeleistung wird nur mit `CP_WIFI_TX_POWER` gesetzt (im Skript nicht gesetzt; Lukas Startskript setzt 15).
- Adressvergabe (`/tmp/dhcp2.opts`, SIGHUP an dnsmasq) wird nur angefasst, wenn "WLAN-Internet" eingeschaltet ist (Standard aus; Zwischenspeicher im Skript nach /tmp umgelenkt).
- Dauerhafte Schreibziele des Dienstes: nur `/mnt/persist/carplay/wireless_policy.conf` und `/mnt/persist/carplay/wifi_internet`. Beide sind im Skript nach /tmp/wcp umgelenkt (`CARPLAY_SI_POLICY_PATH`, `CP_WIFI_INTERNET_CACHE`).
- Ohne `CP_SI_CONTROL` läuft der Dienst im Einzelbetrieb (kein Smartphone-Dienst nötig). Ohne Java-Teil öffnen sich seine Startsperren nach 35 s von selbst.
- Protokoll geht auf die Fehlerausgabe (Skript fängt sie in /tmp ab und maskiert Adressen, lange Hex-Folgen, Namen; Zeilen mit Netzname oder Passwort werden ausgelassen).

### MHI2-Befund: Identität fehlt in dio_manager.json
Der Dienst liest Name, Hersteller und Firmware aus `dio_manager.json` (`iap2.accessoryIdentification`). **Diesen Abschnitt gibt es auf MHI2 nicht** (dort steht die Identität in `/etc/mm/iap2.cfg`, Abschnitt `[accessory]`). Ohne Abhilfe bricht der Dienst schon beim Einlesen ab. Für den Test legt das Skript eine kleine eigene `dio_manager.json` in /tmp/wcp/cfg an (Werte aus Mirkos `iap2.cfg`: AUDI MMI / HARMAN / CLU6_MMX2_AU_ER_G22_314PROD) und zeigt nur dem Dienst dorthin (`IPL_CONFIG_DIR_DIO_MANAGER`). Modell, Hardware und Seriennummer werden auf die Werte aus `iap2.cfg` gesetzt (MIB2 / 1.0.0 / Media_1.0.61.1), damit keine Adresse in der Seriennummer steckt. Für den späteren Dauerbetrieb braucht der Port eine feste Lösung (Dienst liest unter MHI2 `iap2.cfg`).

### Gerätedaten (wireless_autoconf)
Liest nur: `/tmp/uaputl.cfg`, `/mnt/persist/var/fw/persistence.sqlite` (schreibgeschützt geöffnet), `/tmp/carplay_bdaddr`, uap0-Adresse, und fragt die Zusatzplätze per uaputl ab. Braucht `libsqlite3.so.1` und `libz.so.2`. **Offen, erst der Lauf zeigt es:** ob beide Bibliotheken auf MHI2 da sind und ob die Datenbank auf MHI2 dieselben Schlüssel hat (Rückgabe 78 = passt nicht). Ergebnisdatei mit Zugangsdaten bleibt in /tmp/wcp und wird am Ende gelöscht.

### Was der Lauf zeigen soll
Ob das iPhone das Auto über Bluetooth als CarPlay-Gerät anspricht, die iAP2-Verbindung zum Dienst aufbaut und die Authentifizierung mit dem Chip durchläuft. Bild und Ton kommen dabei noch nicht (Empfänger-Brücke und mDNS fehlen); das iPhone bricht den Aufbau danach ab.

### Probelauf am Rechner (25.12.2026, mksh, nachgebaute Programme)
17 Fälle mit der korrigierten Fassung, alle wie beabsichtigt: Prüfung allein; Start mit Ende nach Zeit; Dienst beendet sich selbst; Dienst ignoriert SIGTERM (wird hart beendet); Rückbau schlägt fehl (Rückgabe 2, Meldung "weichen ab"); jede Voraussetzung einzeln nicht erfüllt (btstack anders/fehlt, Adressdatei fehlt, Hotspot aus, iPhone am Kabel, Dienst läuft schon, Steuermarke liegt da); Hilfsprogramm 75/78; Einstellungen abgelehnt; Prüfprogramm defekt. In keinem Fall blieb ein Prozess oder eine Datei in /tmp/wcp zurück, in keiner Ausgabe standen Netzname, Passwort, Adressen oder Gerätenamen. Starter mit beiden Markierungen geprüft (START hat Vorrang).
Aus dem ersten Durchgang behoben: zwei Stellen, die unter `set -u` mit "parameter not set" abbrachen; Abhängigkeit von `printf` (auf dem MMI ungeprüft) entfernt, bei nicht lesbaren Zugangsdaten bricht das Skript ab; Rückgabe 2 bei fehlgeschlagenem Rückbau; Notaus bei Unterbrechung.
Nicht am Rechner prüfbar: das echte Verhalten von uaputl, sed und des Dienstes auf QNX.

**25.12.2026, ca. 12:05 Uhr:** Nach Mirkos Freigabe liegen Stufe 1c (stufe1c.sh, wireless_autoconf, stufe1c.lst, neuer Starter custom.sh) und die Markierung `STUFE_1C_START` auf der Karte; alle Dateien gegen das Projekt geprüft. Nach dem Lauf Markierung in `STUFE_1C_START.erledigt` umbenennen und Protokoll `stufe1c_start_letzter_lauf.log` nach `ergebnisse/geraet/` übernehmen.

## Stufe 1c, Lauf 1 (25.12.2026, ca. 12:08 Uhr; Protokoll: ergebnisse/geraet/stufe1c_start_2026-12-25_lauf1.log)
- Voraussetzungen erfüllt, Programme geprüft. `wireless_autoconf` lädt auf MHI2 (libsqlite3 kommt als `/mnt/app/eso/lib/libsqlite3_icu.so`, libz.so.2 vorhanden).
- Zusatzplätze des Zugangspunkts: 14 Plätze (Index 0–13), alle mit Maske 0x00, also frei.
- **Abbruch im Lesen von `/tmp/uaputl.cfg`** (Rückgabe 75, "waiting for valid /tmp/uaputl.cfg"). Der Dienst wurde nicht gestartet, nichts geändert.
- Ursache laut Quelltext: das Hilfsprogramm verlangt genau je eine Zeile `SSID=`, `PSK=` (64 Hex-Zeichen) und `Channel=` mit Kanal 1–13. Vorlage in Mirkos `connectionmanager`: `Channel=%u,%s`, `SSID="%s"`, `PSK=%s`, dazu `ChanList=1,6,11`. Da der Zugangspunkt "Mode = ACS" meldet und der Kanal von Start zu Start wechselt, steht dort **vermutlich Kanal 0 (automatisch)**; das ist noch nicht belegt.
- Anpassung im Skript (am Rechner geprüft, Gerätedatei bleibt unberührt): Es zeigt den Aufbau der Datei (Schlüsselnamen, bei SSID/PSK/AP_MAC nur die Länge), arbeitet auf einer Kopie in /tmp/wcp und trägt dort bei Kanal 0 den Kanal ein, auf dem der Zugangspunkt gerade sendet (`uaputl sys_cfg_channel`).
- Für den Dauerbetrieb offen: Lukas Installer legt auf MHI2Q einen festen Kanal fest. Auf MHI2 ist zu entscheiden, ob der Kanal fest eingestellt wird oder ob das Hilfsprogramm bei Kanal 0 den aktuellen Kanal liest.
- Hinweis von Mirko (25.12.): Im Green Menu (GEM) lässt sich ein fester WLAN-Kanal einstellen. Das ist der naheliegende Weg für den Dauerbetrieb, falls sich Kanal 0 (automatisch) als Ursache bestätigt. Für den Testlauf nicht nötig; erst nach dem Ergebnis von Lauf 2 entscheiden.

## Stufe 1c, Lauf 2 (25.12.2026, ca. 12:17 Uhr; Beleg: Foto vom Bildschirm, Protokoll noch von der Karte zu übernehmen)
- **Kanal 0 bestätigt:** "Kanal steht auf automatisch (0); für diesen Lauf gilt der aktuelle Kanal 11". Mit der Kopie kam das Hilfsprogramm durch alle Prüfungen (Konfiguration, Datenbank, Passwortabgleich, Adressen, freier Zusatzplatz).
- **Abbruch erst beim Schreiben:** "failed to write /tmp/wcp/wcp.env", Rückgabe 1. Dienst nicht gestartet, nichts geändert.
- Ursache: Das Hilfsprogramm schreibt eine Zwischendatei und benennt sie um. `/tmp` auf QNX kann nicht umbenennen (steht so auch in Lukas `carplay.env`: "QNX /tmp lacks rename"). Mein Fehler im Entwurf.
- Behoben: Gerätedaten, Policy-Datei und Internet-Merker liegen jetzt in `/ramdisk/wcp` (qnx4-Dateisystem im Arbeitsspeicher, ebenfalls flüchtig; `/ramdisk` ist laut Zustandsprüfung eingebunden). Das Skript prüft vorab, ob dort Anlegen und Umbenennen geht, und räumt den Ordner am Ende und bei jedem Abbruch weg. Am Rechner erneut durchgespielt (9 Fälle, darunter nicht nutzbarer Ordner).
- Folgerung für den Dauerbetrieb: Die Datenbank auf MHI2 hat die Schlüssel, die das Hilfsprogramm erwartet (Passwort passt zum PSK). Offen bleibt nur der Kanal (fest einstellen im Green Menu oder Hilfsprogramm anpassen).

## Stufe 1c, Lauf 3 (25.12.2026, ca. 12:28 Uhr; Protokoll: ergebnisse/geraet/stufe1c_start_2026-12-25_lauf3.log)
**Der Dienst läuft auf MHI2.** Gerätedaten erzeugt (Kanal 11, Zusatzplatz 2), Einstellungen angenommen, Dienst 240 s gelaufen, danach beendet, Kennzeichen entfernt, Zusatzplätze wie vorher.
- Verbindung Eingriff ↔ Dienst steht: `[cp-graft] bridge up channel=4 gen=0 linked=0 rejects=0`; nach dem Ende `bridge down cause=4` und wieder "waiting for daemon".
- **Kein iPhone hat sich gemeldet** (linked=0, rejects=0, keine RFCOMM-Zeile). Mirko: das iPhone hatte währenddessen eine WLAN-CarPlay-Verbindung zu seinem Nachrüst-Display. Ein iPhone führt nur eine CarPlay-Sitzung; für den nächsten Lauf muss diese Verbindung getrennt sein.
- **Zwei Rücksetzungen von WLAN und Bluetooth während des Laufs** (Dienst +77 s und +208 s, das sind rund 2:23 und 4:34 nach dem Start des MMI): `uap0 interface down/detached`, danach `/tmp/uaputl.cfg updated`, und im Systemprotokoll jeweils ein neues `[cp-graft] init ok`. Der Dienst hat beide Male selbst wieder aufgesetzt. **Ursache offen**: Der Lauf begann etwa eine Minute nach dem Start des MMI, es kann also der normale Hochlauf sein (connectionmanager schreibt die Konfiguration neu und startet den Zugangspunkt); es kann auch am Dienst liegen. Der Dienst selbst enthält keinen Befehl, der den Zugangspunkt stoppt.
- **Mein Fehler:** Die Sendeleistung blieb nicht unberührt. Ohne `CP_WIFI_TX_POWER` fordert der Dienst standardmäßig 18 dBm an (abschalten nur mit `off`). Angefordert wurde dreimal, die Rückmeldung blieb jeweils 8 dBm ("TX power 8 -> 8 dBm (requested 18)"). Im Skript jetzt `CP_WIFI_TX_POWER=off`.
- `/tmp/dhcp2.opts` war vor dem Lauf nicht da und danach da. Inhalt nicht erfasst; entweder die Namensserver-Zeile des MMI (Werksverhalten, wenn die Mobilfunkverbindung steht) oder die Sperrzeile des Dienstes (nur bei "WLAN-Internet an", was nicht gesetzt war). Flüchtig, Neustart setzt zurück.
- Anpassungen für Lauf 4 (am Rechner geprüft): Sendeleistung aus; 90 s Beobachtung OHNE Dienst vor dem Start (zählt Anmeldungen des Eingriffs und prüft, ob das MMI die Hotspot-Konfiguration neu schreibt); dieselbe Zählung während des Dienstes; Art des Inhalts von dhcp2.opts; Uhrzeit/Startzeit des MMI.
- 25.12., ca. 12:40 Uhr: Fassung für Lauf 4 und Markierung `STUFE_1C_START` auf der Karte, geprüft.
- Nachtrag von Mirko zu Lauf 3: Er hat während des Laufs am iPhone die CarPlay-Verbindung zum Nachrüst-Display getrennt und Bluetooth neu verbunden; die Unterbrechungen fielen damit zusammen. **Noch nicht belegt** ist, dass das Neuverbinden des iPhones die Rücksetzung von uap0 und die erneute Anmeldung des Eingriffs auslöst. Lauf 4 trennt das: 90 s ohne Dienst und ohne Handgriff am iPhone, danach Dienst und erst dann Bluetooth aus/ein. Fällt eine Rücksetzung genau auf den Handgriff, ist zu klären, was das MMI beim Verbinden eines Telefons mit dem Funkbaustein macht (wichtig für CarPlay, weil dort Bluetooth-Verbindung und WLAN direkt aufeinander folgen).

## Stufe 1c, Lauf 4 (25.12.2026, ca. 12:45 Uhr; Protokoll: ergebnisse/geraet/stufe1c_start_2026-12-25_lauf4.log)
- **Ohne Dienst ruhig:** 90 s Beobachtung, keine neue Anmeldung des Eingriffs, Hotspot-Konfiguration unverändert. Der Lauf begann rund 3:50 nach dem Start des MMI.
- Dienst 240 s gelaufen, Sendeleistung nicht mehr angefasst, sauber beendet, Kennzeichen entfernt, Zusatzplätze wie vorher.
- **Eine Rücksetzung von WLAN und Bluetooth, 60 s nach Dienststart** (`uap0 interface down/detached`, neues `[cp-graft] init ok` im Systemprotokoll, Zugangspunkt nach 7 s wieder da). Der Inhalt der Hotspot-Konfiguration blieb gleich (nur neu geschrieben). Ob sie mit Mirkos Handgriff am iPhone (Bluetooth aus/ein) zusammenfällt, ist noch zu klären.
- **Wieder kein iPhone am Dienst:** `linked=0 rejects=0`. Das iPhone hat den CarPlay-Kanal (RFCOMM 4) nicht geöffnet, auch nicht abgewiesen vor dem Dienststart. Es spricht das Auto also bisher gar nicht als CarPlay-Gerät an.
- `/tmp/dhcp2.opts`: Namensserver-Zeile des MMI (Werksverhalten), nicht vom Dienst. Damit ist auch der Befund aus Lauf 3 erklärt.
- Nächster Schritt: im Quelltext klären, wer die erste Verbindung aufbaut (iPhone von sich aus oder das Auto wählt das iPhone an) und was dafür ohne den Java-Teil fehlt (Auftrag an Agenten vergeben, 25.12. ca. 13:00 Uhr).

## Wer baut die erste Verbindung auf? (Quelltext-Auswertung 25.12.2026, Kernpunkte von mir nachgeprüft)
- Beide Wege gibt es: Das iPhone öffnet von sich aus den Kanal des Eingriffs, **oder das Auto wählt das iPhone an** (Dienst schickt CONNECT_REQUEST, Eingriff baut die Verbindung auf und fragt beim iPhone den iAP2-Dienst ab).
- Ein iPhone, das schon vor dem Umbau gekoppelt war, öffnet den Kanal offenbar nicht von selbst (Läufe 3 und 4: `linked=0 rejects=0`). Bei Luka stößt deshalb der Bildschirmteil (`CarPlayBtProfileGuard`) die Anwahl an: Er schreibt für ein verbundenes, noch unbekanntes Telefon `/tmp/carplay_bt_probe` mit dem Inhalt `AA:BB:CC:DD:EE:FF <ms> <seq>` (Adresse in üblicher Schreibweise; der Dienst dreht sie selbst um, `uap_watch.rs` poll). Der Dienst prüft die Datei alle 0,5 s und reagiert auf Änderungen (`lib.rs`, "new-peer BT probe received"), danach "requesting outbound iAP2".
- Voraussetzung: Der Eingriff meldet dem Dienst, dass Anwählen möglich ist (CONNECT_READY, nur wenn `dial_registered`; das `cmgr=1` in der Anmeldezeile betrifft den anderen Handler). Ob das auf MHI2 gesetzt ist, zeigt erst der Lauf: Fehlt die Zeile "probe received", ist es nicht gesetzt.
- Ohne Bildschirmteil und ohne Policy-Datei wählt der Dienst von sich aus nie an. Das erklärt die Läufe 3 und 4.
- Nichts im Dienst oder Eingriff startet Bluetooth oder den Zugangspunkt neu; die "uap0 reset"-Zeilen sind Reaktionen auf Änderungen von außen.
- Mirko zu Lauf 4: Er hat die Bluetooth-Verbindung kurz nach dem Hinweis in den iPhone-Einstellungen getrennt und durch Antippen neu verbunden. Die Rücksetzung kam 60 s nach Dienststart. Zusammenhang weiter offen; Lauf 5 läuft ohne Handgriff am iPhone und zeigt, ob das MMI dann ruhig bleibt.

### Anpassung für Lauf 5 (am Rechner geprüft, auf der Karte seit ca. 13:05 Uhr)
Liegt auf der Karte `mod/wcp/iphone_bt.txt` (eine Zeile, Adresse des iPhones, von Mirko selbst angelegt), schreibt das Skript 15, 75 und 135 s nach Dienststart die Anstoßdatei `/tmp/carplay_bt_probe` und löscht sie am Ende. Die Adresse wird nie angezeigt oder protokolliert (geprüft). Ohne die Datei läuft alles wie in Lauf 4. Die Adresse gehört nicht in den Chat und nicht ins Projekt.

## Stufe 1c, Lauf 5 (25.12.2026, ca. 13:08 Uhr; Protokoll: ergebnisse/geraet/stufe1c_start_2026-12-25_lauf5.log)
- Ohne Dienst wieder ruhig (90 s).
- **Anwählen wird unterstützt und angestoßen:** alle drei Anstöße kamen an ("new-peer BT probe received", 1,5 s später "requesting outbound iAP2"). Der Eingriff hat also CONNECT_READY gemeldet (`dial_registered` gesetzt).
- **Jede Anwahl endet mit einem Neustart von btstack:** rund 5 s nach "requesting outbound iAP2" (einmal 5 s nach der zweiten Anforderung) fällt `uap0` weg, und im Systemprotokoll steht ein neues `[cp-graft] init ok` (Anmeldungen: vor dem Dienst 1, danach 4 = drei Neustarts bei drei Anstößen). Keine Verbindung zum iPhone (`linked=0`). Bluetooth und Hotspot kommen nach etwa 7 s von selbst wieder.
- Damit sind auch die Rücksetzungen aus Lauf 3 und 4 sehr wahrscheinlich Neustarts von btstack gewesen (dort ohne Anwahl, aber bei laufendem Dienst und Neuverbinden des iPhones; denkbar ist, dass das iPhone dann von sich aus den Kanal öffnete und der Annahmeweg ebenfalls abstürzt). Nicht belegt.
- **Folgerung:** Im Verbindungsweg des Eingriffs stimmt auf MHI2 mindestens eine Stelle nicht (Strukturfeld oder Bibliotheksaufruf). Anmeldung (SDP, RFCOMM-Kanal, EIR) und Leerlauf sind in Ordnung. Offene Punkte aus der Analyse passen dazu: remDev +0x0c und Strukturgrößen waren nur "wahrscheinlich".
- **Ohne laufenden Dienst gab es bisher keinen Neustart** (zwei Beobachtungen je 90 s, mehrere Fahrzeugstarts, Bluetooth-Musik lief). Keine weiteren Anwahl-Läufe, bis die Ursache gefunden ist.
- Nächste Schritte: (1) Absturzhinweise vom Gerät lesen (`absturz.sh`, nur lesen; Markierung `ABSTURZINFO`, seit ca. 13:25 Uhr auf der Karte) – Absturzadresse aus dem Systemprotokoll, falls das MMI seit Lauf 5 nicht neu gestartet wurde. (2) Verbindungsweg des Eingriffs (dial_tick, SDP-Abfrage, RFCOMM-Client, Annahme) Feld für Feld gegen das MHI2-btstack prüfen.

## Statische Prüfung des Anwahlwegs (25.12.2026, ca. 13:30 Uhr)
- Die drei Funktionen des Anwahlwegs werden im MHI2-btstack über Lukas unveränderte Befehlsfolgen gefunden: CMGR_CreateDataLink 0x253494, CMGR-Gegenstelle 0x2525d8 (Handler +0x0c → +0x2c = remDev, nimmt selbst die SDK-Sperre), CMGR_RegisterHandler 0x2534dc, CMGR_RemoveDataLink 0x2530c8, SDP-Abfrage 0x1d582c, RF_Open 0x242028. Die Funktionsanfänge sind also befehlsgleich mit MHI2Q; die Ursache liegt nicht an einer falsch gefundenen Funktion.
- Vor dem Absturz steht keine einzige "dial"-Zeile des Eingriffs im Systemprotokoll. Der Eingriff schreibt solche Zeilen bei jedem Fehlerzweig und nach dem Öffnen des RFCOMM-Kanals. Der Absturz liegt also entweder sofort am Anfang (CMGR_CreateDataLink, erste SDP-Abfrage) oder innerhalb des RFCOMM-Öffnens.
- Ohne Absturzadresse lässt sich das am Rechner nicht weiter eingrenzen (Lukas MHI2Q-btstack liegt nicht vor, nur seine Signaturen).
- Vorbereitet (am Rechner geprüft, Skript auf der Karte, **ohne Markierung**, wartet auf Mirkos Freigabe): Kurzlauf mit einer einzigen Anwahl (20 s Beobachtung, Dienst 60 s, Anstoß nach 15 s), danach liest das Skript sofort die Absturzmeldung aus dem Systemprotokoll (maskiert, nur ins Protokoll auf der Karte), listet Speicherabbilder (nur Namen) und vergleicht die Prozessnummer von btstack vorher/nachher.
- 25.12., ca. 13:32 Uhr: Mirko: MMI war aus. Markierung STUFE_1C_START für den Kurzlauf (eine Anwahl, danach Absturzhinweise) gesetzt; ABSTURZINFO zurückgezogen.

## Stufe 1c, Lauf 6: Kurzlauf mit einer Anwahl (25.12.2026, ca. 16:25 Uhr; Protokoll: ergebnisse/geraet/stufe1c_start_2026-12-25_lauf6.log)
Vorher hat Mirko das iPhone am MMI gelöscht und neu gekoppelt (MMI danach aus gewesen). Beobachtung beim Koppeln, nur mit dem geänderten btstack: nach Kopplungs- und Kontaktanfrage eine längere Ladezeit, dann schließt das Fenster.
- 20 s ohne Dienst ruhig. Anwahl nach 15 s angefordert; 5,0 s später fällt `uap0` weg (wie in Lauf 5, auf die Zehntelsekunde gleich: 16,7 → 21,8 s).
- **btstack ist als Prozess neu gestartet worden:** Prozessnummer vorher 1683546, nachher 9805914; Aufrufargument vorher `btstack 1`, nachher `btstack 7`.
- **Im Systemprotokoll steht dazu keine einzige Zeile** (kein Signal, kein Abbruch), und in den durchsuchten Ordnern liegt kein Speicherabbild. Das MMI protokolliert Abstürze dort also nicht.
- `rejects=0` nach 21 Minuten Laufzeit mit neu gekoppeltem iPhone: In diesem Start hat das iPhone den Kanal nicht von sich aus zu öffnen versucht (oder der Zähler erfasst das nicht).
- Die immer gleiche Verzögerung von rund 5 s und das Fehlen jeder Absturzmeldung passen auch zu einer anderen Erklärung als einem Speicherfehler: **btstack hängt** (z. B. an der SDK-Sperre) und wird von einer Überwachung nach 5 s beendet und neu gestartet. Nicht belegt.
- Statisch geprüft: Sperre/Entsperren (0x2888d4/0x288848) nutzen einen Mutex aus einem Kontext (+4), angelegt über `osal::MutexOps` mit Parametern (1,1,0). CMGR-Gegenstelle nimmt die Sperre selbst noch einmal; der Eingriff ruft sie bei gehaltener Sperre auf. Ob der Mutex mehrfach vom selben Thread genommen werden darf, ist am MHI2 nicht belegt.
- Nächster Schritt (Skript auf der Karte, ohne Markierung, am Rechner geprüft): derselbe Kurzlauf, zusätzlich zeichnet das Skript nach dem Anstoß 12 s lang im Sekundentakt die Thread-Zustände von btstack auf (`pidin -p btstack`, nur lesen). Daran ist zu sehen, ob das Programm hängt (Thread wartet auf Mutex, mit Besitzer) oder sofort endet.
- Falls das nicht reicht: Eingriff mit zusätzlichen Protokollzeilen an jedem Schritt des Anwahlwegs neu bauen (die letzte Zeile vor dem Neustart zeigt die Stelle). Das bedeutet einen neuen Tausch von btstack (Stufe 1b) und braucht Mirkos Freigabe.
- 25.12., ca. 16:35 Uhr: Mirko hat den erweiterten Kurzlauf (Thread-Zustände) freigegeben; Markierung STUFE_1C_START gesetzt.

## Stufe 1c, Lauf 7: Kurzlauf mit Thread-Aufzeichnung (25.12.2026, ca. 16:36 Uhr; Protokoll: ergebnisse/geraet/stufe1c_start_2026-12-25_lauf7.log)
- Anstoß bei 15 s, Anforderung des Dienstes bei 16,85 s, `uap0` weg bei 21,0 s.
- Thread-Zustände von btstack (47 Threads): Proben 1 und 2 unverändert (alle warten normal). **Probe 3 und 4: Threads im Zustand STOPPED.** Proben 5–7: kein Prozess. Ab Probe 8: neuer Prozess (49 Threads).
- Deutung: btstack hängt nicht, sondern **endet kurz nach der Anforderung durch ein Signal** (innerhalb von etwa 1–2 s) und wird dabei angehalten, wie es beim Schreiben eines Speicherabbilds geschieht. Die Vermutung "hängt und wird nach 5 s beendet" ist damit widerlegt; die 5 s sind die Dauer von Beenden und Neustart.
- Prozessnummer vorher 11706458 (`btstack 8`), nachher 14024794 (`btstack 9`). Das Argument zählt offenbar die Starts von btstack hoch, auch über Neustarts des MMI hinweg (1 → 7 nach sechs Abstürzen, 8 beim nächsten Start, 9 nach diesem Absturz). **Bedeutung unbekannt**; solange unklar ist, ob eine Überwachung bei hohem Zähler anders reagiert, keine weiteren provozierten Abstürze.
- Statisch geprüft: die SDP-Abfrage (0x1d582c) benutzt genau die Felder, die der Eingriff setzt (+8 Gegenstelle mit +0x0c==1 und +0x26==3, +0x0c Art, +0x10/+0x14 Parameter, +0x18 Rückruf; Gegenstelle +0x1b8 Liste, +0x22c laufende Abfrage). Dort liegt der Fehler nicht. Offen bleiben CMGR_CreateDataLink (0x253228 innen), der Rückruf der SDP-Abfrage und RF_Open.
- Nächster Schritt (nur lesen, Markierung `ABSTURZINFO` seit ca. 16:50 Uhr auf der Karte): suchen, ob ein Abbildschreiber läuft (`dumper`, mit Zielordner) und ob Speicherabbilder der bisherigen Abstürze irgendwo liegen. Ein Abbild enthält die Absturzadresse und macht weitere Abstürze unnötig.

## Leselauf "Absturzhinweise" (25.12.2026, ca. 19:15 Uhr; Protokoll: ergebnisse/geraet/absturz_2026-12-25.log)
- **Das MMI schreibt Speicherabbilder:** `dumper -v -m -z 9 -w -n -d /mnt/ota/system/core` läuft (aus `boot.sh`, `COREFILES_DIR=/mnt/ota/system/core`; ohne die Merkdatei `/mnt/system/dumper_flag_fullheap` ohne Heap). Diesen Ordner hatte meine Suche nicht erfasst; die Abbilder der bisherigen Abstürze liegen sehr wahrscheinlich dort (komprimiert, fortlaufend nummeriert).
- Systemprotokoll (`slogger -s 500k`) enthält keine Absturzzeilen. btstack läuft als `btstack 9`.
- Vorbereitet, am Rechner geprüft, auf der Karte **ohne Markierung**: `kern.sh` (Markierung `KERNKOPIE`) listet den Ordner (Namen, Größen, Zeit, freier Platz) und kopiert die zwei neuesten Abbilder von btstack nach `mod/wcp/kern/` auf der Karte. Am Gerät wird nichts geändert oder gelöscht.
- Datenschutz: Ein Abbild enthält Arbeitsspeicher von btstack (u. a. Kopplungsschlüssel, Adressen gekoppelter Geräte). Es bleibt auf Karte und Lexar, wird nirgends hochgeladen; ausgewertet werden nur Absturzstelle, Register und Aufrufkette. Braucht Mirkos Zustimmung.
- 25.12., ca. 19:25 Uhr: Mirko hat der Kopie der Speicherabbilder zugestimmt; Markierung KERNKOPIE gesetzt.

## URSACHE GEFUNDEN: Absturz von btstack bei der Anwahl (25.12.2026, ca. 19:30 Uhr)
Quelle: Speicherabbild `btstack.core.gz` aus `/mnt/ota/system/core` (Kopie mit Mirkos Zustimmung auf der Karte unter `mod/wcp/kern/` und im Projekt unter `ergebnisse/geraet/kern_privat/` – enthält persönliche Daten, nicht weitergeben). Protokoll: ergebnisse/geraet/kern_2026-12-25.log.
- Abgestürzter Thread 12: Signal 10 (SIGBUS), Befehlszeiger **0x51cc80**, also im Code des Eingriffs (Segment ab 0x519000), Rücksprung 0x51cb50.
- Der Befehl dort: `ldrh r3, [r2]` am Anfang von `phone_rfcomm_channel` (`phone_sdp.h`), mit r2 = 0x2e7729 (ungerade Adresse) und r1 = 0x18 (24 Byte Antwort). Der Compiler hat `p[0] << 8 | p[1]` zu einem 16-Bit-Ladebefehl zusammengefasst.
- **Auf dem MHI2 (Tegra 3, QNX 6.5) führt ein unausgerichteter Speicherzugriff zu SIGBUS.** Lukas Bau des Eingriffs (clang, `-march=armv7-a`) erlaubt solche Zugriffe; auf MHI2Q stört das offenbar nicht. Lukas Rust-Zielbeschreibung hat `+strict-align` schon, sein Opus-Bau `-mno-unaligned-access` ebenfalls; nur der Eingriff nicht.
- Gute Nachricht darin: Die Anwahl selbst hat funktioniert. Verbindung angelegt, Dienste-Abfrage gesendet, **das iPhone hat mit 24 Byte geantwortet** (es bietet den gesuchten iAP2-Dienst an); der Absturz geschah beim Auswerten dieser Antwort. Die Strukturfelder des Verbindungswegs bis dorthin stimmen also.
- Behebung: `-mno-unaligned-access` in `wireless/graft/build_universal_blob.py` (Arbeitsbaum und Baukopie), Neubau über den Bau-Wächter angefordert (anfrage-1798223328).
- Nebenbefunde im Ordner `/mnt/ota/system/core`: Abbilder btstack.core.gz, btstack.1–3.core.gz und fünf `btstack-failure-dump*.tar.gz` (von btstack selbst geschrieben; `failure_reason.txt` im neuesten: "Watchdog Timedout"), dazu ältere Abbilder anderer Programme (gemib, AppStartATF, dio_manager, displaymanager u. a.), die nicht von uns stammen müssen. Belegung von /mnt/ota: 4 %.
- Danach nötig: neues `btstack.neu` erzeugen, offline prüfen, Tausch wie in Stufe 1b (braucht Mirkos Freigabe), Kurzlauf wiederholen.

## Berichtigte Fassung des Eingriffs (25.12.2026, ca. 19:40 Uhr) – vorbereitet, Tausch wartet auf Mirkos Freigabe
- Neubau fehlerfrei (Bau-Wächter, Rückgabe 0). `paket/stufe1d/btstack.neu`: 1933312 Byte, SHA-256 7c434498…0ae6 (alte Fassung b32abb35…3e70 heißt in der Liste jetzt `btstack.alt`). 12 geänderte Byte im Originalbereich wie zuvor; Segmente 0x519000/0x51e000.
- Nachgeprüft: `phone_rfcomm_channel` liest jetzt byteweise (`ldrb`/`ldrb`/`orr` statt `ldrh`+`rev`). Der Dienst ist schon mit `+strict-align` gebaut (Zielbeschreibung der Toolchain).
- `stufe1b.sh` erweitert: Zustand ALT (erste geänderte Fassung) wird erkannt und durch die berichtigte ersetzt; das Original muss dabei als geprüfte Kopie vorliegen (Gerät `btstack.wcp-stock`, sonst Karte). Aus dem Probelauf des Agenten (ca. 45 Fälle) behoben: falsche Meldung bei misslungenem Zurückstellen, liegen gebliebene Teilkopie der Sicherung, Rückweg verlangte unnötig `btstack.neu`, Abbruch unter `set -u`, Kartensicherung wird nicht mehr überschrieben, wenn sie schon gültig ist. Danach alle Fälle erneut durchgespielt.
- Starter: nimmt nach gelungenem Einbau die Markierung selbst zurück; der nächste Start führt dann `STUFE_1C_START` aus.
- Auf der Karte (geprüft): neuer Starter, `stufe1b.sh`, `btstack.neu` (berichtigt), `stufe1a.lst` (mit `btstack.alt`). **Noch keine Markierung.**
- 25.12., ca. 19:38 Uhr: Mirko hat Tausch und Kurzlauf freigegeben; Markierungen STUFE_1B_EINBAU und STUFE_1C_START gesetzt.

## STUFE 1 BESTANDEN: Bluetooth-Anmeldung mit dem iPhone (25.12.2026, ca. 19:40 Uhr)
Protokolle: ergebnisse/geraet/stufe1b_einbau2_2026-12-25.log, stufe1c_start_2026-12-25_lauf8.log.
- Tausch: btstack vorher ALT, nachher GEAENDERT (berichtigte Fassung 7c434498…), Sicherungen geprüft. **Gerätezustand jetzt: berichtigtes btstack**; Original als `/mnt/app/eso/bin/apps/btstack.wcp-stock` auf dem Gerät und zweifach auf der Karte.
- Kurzlauf nach Neustart: Anstoß bei 15 s, Anforderung 16,75 s, **RFCOMM verbunden 17,03 s**, iAP2-Marke 17,3 s, Identifikation, **Authentifizierung mit dem Chip bestanden (Phase Authenticated, 19,48 s)**, WLAN-Konfiguration an das iPhone gesendet (0x5703, Kanal 11), `WirelessCarPlayUpdate status=Available`, `CarPlayAvailability wireless_available=true` (21,3 s).
- Kein Absturz: Prozessnummer von btstack vorher und nachher gleich (1658968), keine neue Anmeldung des Eingriffs, kein neues Speicherabbild genannt. Eingriff meldet `dial rf_open … c=2` und `rfcomm connected gen=1`.
- Am iPhone erschien das CarPlay-Kopplungsfenster ("Verbinden … Überprüfe, ob auf dem Fahrzeugdisplay Informationen zu dieser Kopplung angezeigt werden"; Bildschirmfoto von Mirko, 19:41 Uhr).
- Erwartetes Ende: `[receiver-control] START generation 1: Connection refused` (sechsmal) – der Empfänger (Brücke in dio_manager / Smartphone-Dienst) fehlt noch; danach `DNSServiceBrowse failed: -65563` – der mDNS-Dienst läuft nicht in der nötigen Form. Nach 60 s Dienst beendet, Kennzeichen entfernt, Zusatzplätze wie vorher, RFCOMM sauber getrennt.
- Beobachtung: btstack startete diesmal wieder als `btstack 1` (bei den Starts davor 8). Das Argument ist also kein dauerhaft hochlaufender Zähler; vermutlich zählt es Neustarts seit einem Abbruch. Bedeutung weiter ungeklärt.

### Was damit belegt ist
Geänderter Bluetooth-Stack (Anmeldung, Anwahl, SDP-Abfrage, RFCOMM), Brücke Eingriff↔Dienst, iAP2 über Bluetooth, MFi-Authentifizierung mit dem eingebauten Chip, Gerätedaten aus der Einstellungsdatenbank, Apple-Kennzeichen am Zugangspunkt.

### Offen für Stufe 2 (Empfängerseite)
1. Empfänger starten: Lukas Kette (Smartphone-Dienst-Anpassung + Brücke in dio_manager) oder zunächst Einzelbetrieb; auf MHI2 sind Brücke (`DIO_MHI2_BRIDGE_ACTIVE`) und SI-Stellen noch nicht freigeschaltet bzw. nur statisch geprüft.
2. mDNS: `wireless_runtime` verwaltet mdnsd; ohne ihn schlägt die Suche des Dienstes fehl (-65563).
3. Fester WLAN-Kanal (Green Menu) statt Kopie mit eingesetztem Kanal.
4. Identität des Geräts fest lösen (Dienst liest unter MHI2 `iap2.cfg` statt `dio_manager.json`).
5. Bildschirmteil (Java) für den Anstoß der Anwahl und die Bedienung; bis dahin stößt das Skript an.
6. Alle clang-gebauten Teile auf unausgerichtete Zugriffe prüfen (Eingriff erledigt).
- Bildschirmfoto von Mirko (25.12., 19:44 Uhr): In den Bluetooth-Einstellungen des iPhones zeigt der Eintrag des Autos jetzt den Schalter "CarPlay" (eingeschaltet), mit dem Hinweis, dass CarPlay beim Starten des Autos automatisch gestartet wird. Das iPhone führt das MMI also als CarPlay-Fahrzeug. Folge bis Stufe 2: Es kann bei jedem Verbinden einen CarPlay-Aufbau versuchen; ohne laufenden Dienst weist der Eingriff das ab.
- Prüfung "andere Teile mit demselben Compiler" (25.12., ca. 19:50 Uhr): Nur der Bluetooth-Eingriff (`wireless/graft/build_universal_blob.py`, erledigt) und Lukas WLAN-Treiber-Zusatz (`wireless/driver_re/build_universal_wifi_blob.py`) werden für das Gerät mit clang gebaut. Der WLAN-Zusatz ist für MHI2 nicht vorgesehen (anderer Treiber); falls er je gebraucht wird, braucht er dieselbe Einstellung `-mno-unaligned-access`. Alle übrigen Geräteteile baut der QNX-gcc bzw. Rust mit `+strict-align`.
- Stufe 2: Quelltext-Auswertung der Empfängerseite an einen Agenten vergeben (25.12., ca. 19:50 Uhr): kleinster Satz an Bausteinen und Startfolge, damit der Werks-Empfänger die drahtlose Sitzung annimmt.

## Stufe 2 (Empfängerseite): Auswertung der Quelltexte (25.12.2026, ca. 20:00 Uhr; Agentenbericht, Kernpunkte noch von mir nachzuprüfen)
- "Connection refused" heißt: Auf 127.0.0.1:57343 lauscht niemand. Dort erwartet der Dienst im Einzelbetrieb die **Empfänger-Brücke im dio_manager** (`wireless/receiver_bridge/bridge.c`). Protokoll: Anfrage 16 Byte `CPRX`, Version 2, Befehl (START 1, STOP 2, IDENTITY 5, STATUS 6, HEALTH 7), Generation, AirPlay-Port; Antwort 8 Byte `CPRA`.
- Ohne Brücke geht es nicht: Der Dienst braucht START und IDENTITY von ihr. Einen Betrieb "nur Werks-Empfänger" gibt es nicht.
- Kleinster Weg ohne Änderung am Smartphone-Dienst und ohne Bildschirmteil (Einzelbetrieb, von Hand gestartet): (1) Netzregeln (pf) für die AirPlay-Ports auf `uap0` laden, (2) `mdnsd -f` starten (der Fehler -65563 heißt: mdnsd läuft nicht), (3) den Werks-`dio_manager` mit vorgeladenem `libcarplay_hook.so` (enthält die Brücke) starten, (4) den Dienst ohne `CP_SI_CONTROL` starten. Die Brücke startet AirPlay dann selbst (nach 8 s auch ohne Anforderung), meldet `_airplay._tcp` auf Port 5000 an und wartet auf das iPhone.
- Was die Brücke im dio_manager braucht: aufgelöste Stellen (`dio_symbols.h`), Feldabstände (`dio_layout.h`), eine Bytefolge in libairplay (`SetDelegate`), und eine Profildatei `airplay210.profile` (fest einkompilierter Pfad `/mnt/app/root/hooks/…`; für einen Test über `-DCP210_PROFILE_PATH` in flüchtigen Speicher legen). Die Profildatei erzeugt `check_airplay` in `deploy/binpatch/wireless_install.py` aus der libairplay des Geräts.
- Lukas Testinstaller ohne SI (`install_stock210_test.sh`) ändert dauerhaft pf-Dateien unter `/mnt/system/etc` und legt Dateien nach `/mnt/app/root/hooks`. Für uns nicht übernehmen; Handstart aus flüchtigem Speicher ist der kleinere Schritt.
- Ohne Bildschirmteil zu erwarten: evtl. 800×480, keine Bedienung, kein Umschalten des Displays auf CarPlay. Kein Kabel-iPhone während des Tests.
- **Größte Unsicherheiten:** (a) alle MHI2-Werte der Brücke sind nur statisch hergeleitet und auf dem Gerät nie gelaufen (Schalter `DIO_MHI2_BRIDGE_ACTIVE` ist bisher aus); (b) `CP210_*`-Abstände im Hook gegen Mirkos libairplay noch nicht geprüft; (c) ob `dio_manager` außerhalb des Smartphone-Dienstes von Hand sauber hochkommt.

### Geplante Teilschritte Stufe 2
- 2a (nur am Rechner): Kernpunkte des Berichts nachprüfen; `CP210_*`-Abstände und Profil gegen Mirkos libairplay; Brücke mit `DIO_MHI2_BRIDGE_ACTIVE` und flüchtigem Profilpfad bauen; pf-Regeln aus Mirkos eigener pf.conf ableiten.
- 2b (Gerät, nur lesen): pf-Regeln, mdnsd, laufende Prozesse/Sperren, Speicherplatz in /ramdisk aufnehmen.
- 2c (Gerät, flüchtig): mdnsd + pf aus /tmp, dio_manager mit Hook von Hand, noch ohne iPhone: kommt die Brücke hoch (`[dio-bridge] listening=57343`)? Bei Absturz: Speicherabbild auswerten.
- 2d: Dienst dazu, Anwahl, erstes Bild.
- 2a, erste Ergebnisse (25.12., ca. 20:10 Uhr): Profildatei für Mirkos libairplay erzeugt (`paket/stufe2/airplay210.profile`, 23 Stellen, srcvers-Aufrufstelle 0x1d658, Prüfsumme 34503a9f…). Der gebaute Hook braucht `libbacktrace.so.1`, `libz.so.2`, `libsocket.so.3`, `libm.so.2`; ob `libbacktrace.so.1` auf dem MHI2 vorhanden ist, lässt sich aus der Sicherung nicht sagen (Systembibliotheken liegen nicht im App-Abbild).
- 2b vorbereitet und am Rechner geprüft, auf der Karte mit Markierung `STUFE_2B` (nur lesen): `stufe2b.sh` sucht die Bibliotheken, macht eine Ladeprobe des Hooks und von dio_manager (ldd an Kopien in /tmp), nimmt die geltenden pf-Regeln, mdnsd/dio_manager/Smartphone-Dienst, Sperrdateien, Speicherplatz und lauschende Ports auf. Der Hook auf der Karte ist der gesperrte Bau (Brücke aus); er wird nur für die Ladeprobe benutzt, nicht gestartet.

## Stufe 2a am Rechner (25.12.2026, ca. 20:00–20:15 Uhr)
- **Nachrichten-Layout der AirPlay-Bibliothek passt:** Alle 13 Abstände `CP210_MSG_*` (0x2010 … 0x20a8) werden in Mirkos libairplay benutzt, Methode/Pfad genau in der Anfragefunktion 0x2b9f0 (0x201c/0x2020/0x204c/0x2050), Antwortzeiger +0xc8 ebenfalls dort. Gleiche Quellversion 210.81, gleiches Strukturlayout.
- **Hook für Stufe 2 gebaut** (`paket/stufe2/libcarplay_hook.stufe2.so`, aus `build/wireless_stufe2`): Brücke eingeschaltet (`-DDIO_MHI2_BRIDGE_ACTIVE`), Profilpfad `/ramdisk/wcp2/airplay210.profile` (neuer Schalter `CP210_PROFILE_VOLATILE` in `stock210_profile.h`). Der Hauptbau bleibt die gesperrte Fassung. `bauen_mhi2.sh` baut beide.
- **Abfangtabelle** (`arbeit/tmp_agent/sym/abfang_tabelle.txt`): Der Hook exportiert 69 Funktionen. Davon importieren dio_manager oder seine Bibliotheken 14 (u. a. `AirPlayReceiverServerCreate`, `…SetDelegate`, `…RequestUI`, `DNSServiceRegister`, `TXTRecordSetValue`, `HIDDevicePostReport`, `operator new/delete`, `bind`, `close`, `kill`, `sendto`). Weitere werden innerhalb von libairplay über deren eigene Sprungtabelle aufgerufen (z. B. `AirPlayCopyServerInfo`, `AirPlayGetFeatures`, `AudioStreamPrepare/Stop`, `HTTPMessageReadMessage`, `HTTPServerCreate`, `RTPJitterBuffer*`, `SocketRecvFrom/WriteData`). **Etliche ruft Mirkos libairplay direkt auf, ohne Sprungtabelle** (z. B. `AirPlayReceiverSessionSetup/TearDown/Control`, `…Screen_ProcessFrames`, `APSMFiPlatform_*`, `AudioSessionGetSupported*`); dort greift Vorladen nicht. Dafür ist die Profildatei mit 23 Adressen da (Lukas Hook hängt sich dort direkt ein). Zu prüfen bleibt, ob die 23 Adressen alle direkt aufgerufenen Funktionen abdecken, die der Hook braucht.
- **Netzregeln:** Mirkos `pf.conf` hat dieselbe Einfügestelle wie bei Luka ("# WLAN to WLAN traffic" vor `block in quick on $wlan_if from any to ($wlan_if)`) und dieselben Warteschlangen; die vorhandenen Anker (`wlan_data`, `EXLAP`) liegen hinter der Sperrregel und helfen nicht. Für einen Test: Kopie der gerade geltenden Regeldatei in /tmp, Lukas Regelblock davor einsetzen, mit `pfctl -f` laden, am Ende die Originaldatei wieder laden. Welche der vier Dateien (pf.conf, pf.ecm0/mlan0/ppp0.conf) gerade gilt, zeigt Lauf 2b.
- Nächste Schritte: Lauf 2b auswerten; Deckung der 23 Profiladressen prüfen; 2c entwerfen (mdnsd + pf + dio_manager mit Hook, ohne iPhone und ohne Dienst).

## Lauf 2b: Bestandsaufnahme Empfängerseite (25.12.2026, ca. 20:25 Uhr; Protokoll: ergebnisse/geraet/stufe2b_2026-12-25.log)
- **Mein Fehler im Filter:** Das Protokoll enthielt den Netznamen des Hotspots (Zeile `ssid` von ifconfig), eine IPv6-Adresse, aus der sich die Geräteadresse ableiten lässt, und die Adresse der Mobilfunk-Gegenstelle. Alle drei Stellen sind in der Projektkopie und auf der Karte entfernt, der Filter in `stufe2b.sh` ist berichtigt. Künftige Skripte: ifconfig-Ausgaben nur mit diesen Filtern.
- **Bibliotheken vollständig:** libbacktrace.so.1, libsocket.so.3, libm.so.2 in /lib, libz.so.2 und libdns_sd.so.1 in /mnt/app/armle/usr/lib, libc in /proc/boot. Ladeprobe des Hooks (ldd) ohne Fehler; dio_manager löst alle 31 Bibliotheken auf.
- **Netzregeln:** Es gilt die Variante `pf.ecm0.conf` (Regeln für ecm0/ecm1; 120 Filterregeln, 10 NAT/Weiterleitungen, Anker EXLAP, dns_data, mmi_data, wlan_data). Für CarPlay sind nur Regeln auf `carplay0` (Kabel) vorhanden; auf `uap0` fehlen die AirPlay-Ports, und `block drop in quick on uap0 from any to (uap0)` sperrt sie. `/etc/pf*.conf` und `/mnt/system/etc/pf*.conf` haben gleiche Größen (12623 Byte für ecm0, wie die Analyse-Kopie `18_pf.ecm0.conf`, dort ist die Einfügestelle genau einmal vorhanden).
- **Prozesse:** mdnsd und dio_manager laufen nicht (kein iPhone am Kabel); Smartphone-Dienst, displaymanager, connectionmanager, btstack (`btstack 1`), zwei dnsmasq laufen. `/var/run/mdnsd` fehlt, `/mnt/app/armle/usr/sbin/mdnsd` ist vorhanden. `/mnt/app/root/hooks` und `/mnt/persist/carplay` fehlen (keine früheren Einbauten). `/tmp/startupFinishedFlag` vorhanden.
- **Speicher:** /ramdisk 20 MB, davon 107 KB belegt (reicht für Profil, Hook 3,5 MB und Gerätedaten); /mnt/app 276 MB frei; /mnt/persist 6,8 MB frei.
- Zugangspunkt: `uap0` oben, Kanal 11, <MMI-Adresse>/24. Keiner der abgefragten Ports lauscht.

### Planung 2c/2d (25.12.2026, ca. 20:40 Uhr)
- Werksstart von dio_manager laut Mirkos `smartphone_integrator.json` (Abschnitt `carplay`): Arbeitsordner `/mnt/app/eso/bin/apps`, Programm `dio_manager` ohne Parameter, Umgebung `LD_LIBRARY_PATH=/mnt/app/root/lib-target:/eso/lib:/mnt/app/usr/lib:/mnt/app/armle/lib:/mnt/app/armle/lib/dll:/mnt/app/armle/usr/lib` und `IPL_CONFIG_DIR_DIO_MANAGER=/etc/eso/production`; dazu erbt es die Umgebung des Smartphone-Dienstes (im Skript per `pidin env` vom laufenden Dienst ablesen). Werksskript für mdnsd: `/var/run/mdnsd` anlegen (`13_mdnsd.sh`).
- **2c braucht keine Netzregeln** (kein iPhone): nur mdnsd-Ordner, dio_manager mit Hook, beobachten, beenden.
- Netzregeln erst für 2d. Vorgehen: Variante aus den geltenden Regeln bestimmen (ecm1 → `pf.ecm0.conf`; `(mlan0)` → `pf.mlan0.conf`; ppp0 und ecm0 → `pf.conf`; nur ppp0 → `pf.ppp0.conf`), Regelanzahl gegen `pfctl -vnf` der gewählten Datei prüfen, Kopie in /tmp **ohne die drei `load anchor`-Zeilen** (sonst würden die vom connectionmanager gesetzten Ankerregeln, z. B. die Internet-Weiterleitung für WLAN-Geräte, gelöscht), Lukas Regelblock vor "# WLAN to WLAN traffic" einsetzen, laden. Rückbau: dieselbe Datei ohne Regelblock (ebenfalls ohne `load anchor`) laden und `pfctl -sr` mit dem Stand vorher vergleichen. Alle vier Dateien haben die Einfügestelle genau einmal und denselben Bereich.

## Berichtigung und Stand 2a (25.12.2026, ca. 21:00 Uhr)
- **Berichtigung zur Abfangtabelle:** Die Aussage "etliche Funktionen ruft Mirkos libairplay direkt auf" war falsch. Ursache: `readelf -r` ohne `-W` schneidet lange Namen ab, mein Abgleich fand sie deshalb nicht. Mit `readelf -rW` gilt: **32 der vom Hook abgefangenen Funktionen sind in libairplay definiert und werden dort über die eigene Sprungtabelle aufgerufen**, sind also durch Vorladen abfangbar wie bei Luka. Ohne Sprungtabelle sind nur `AirPlayReceiverServerCreate`, `…SetDelegate`, `…RequestUI`, `…SetNightMode` (die ruft dio_manager, dort importiert, also ebenfalls abfangbar) und `RTPJitterBufferReset` (intern nicht aufgerufen). Die Tabelle `arbeit/tmp_agent/sym/libairplay_plt.txt` ist neu erzeugt. Der Agentenbericht zum Hook-Start beruhte in Teil B auf der falschen Tabelle; dessen Folgerungen "tot" gelten nicht.
- Aus dem Agentenbericht weiter gültig (Quelltext): Die Profiladressen dienen nur der Prüfung (23×16 Byte müssen passen), nichts wird im Code überschrieben. Die Brücke startet beim ersten abgefangenen Aufruf: Bildprüfung, Auflösung in Stufen 1–9 (bei Fehler `[dio-symbols] image guard failed stage=N`), dann `[dio-bridge] listening=57343`, `[dio-property] handoff installed`; ohne Smartphone-Dienst nach 8 s Vorstart: `stock display width/height`, `posting first StartAirPlay=1`, `prestarted stock receiver=1`. Bester Erfolgsnachweis: `[dio-bridge] DNSServiceRegister status=0`. Brückenmeldungen gehen auf die Fehlerausgabe. Nötig: `CARPLAY_DIO_OWNER_MODE=wireless`; Kopplungsspeicher über `CP_PAIRING_DIR` umlenkbar (eigener Ordner, Rechte 0700, Dateisystem mit Umbenennen).
- dio_manager verwaltet mdnsd selbst (`dio_manager.json`: Skript `/etc/scripts/mdnsd.sh`, Programm, PID-Datei). Für 2c wird mdnsd deshalb nicht von uns gestartet.

## Stufe 2c vorbereitet (am Rechner geprüft, auf der Karte OHNE Markierung; wartet auf Mirkos Freigabe)
`stufe2c.sh` (Markierung `STUFE_2C`): Prüfungen 1–4 wie Stufe 1c, dann dio_manager von Hand aus `/mnt/app/eso/bin/apps` mit der Werksumgebung plus `LD_PRELOAD=/ramdisk/wcp2/libcarplay_hook.so` (Bau mit eingeschalteter Brücke), Profil und Kopplungsspeicher in `/ramdisk/wcp2`, alle Sperr-/Merkdateien dorthin umgelenkt. 70 s Laufzeit, Ausgabe laufend (maskiert), Ports 5000/5001/7000/7100/57343 und mdnsd bei 20 s, 45 s und am Ende, dann Beenden (notfalls hart), während des Laufs gestarteten mdnsd beenden, Protokollauszüge, neue Speicherabbilder von dio_manager/mdnsd auf die Karte (`kern/`), alles Flüchtige löschen. Kein iPhone, kein Dienst, keine Netzregeln. Probelauf: normal, Absturz mit Abbild, Programm ignoriert Beenden – jeweils ohne Reste und ohne Zugangsdaten im Protokoll.
- 25.12., ca. 20:47 Uhr: Mirko hat Stufe 2c freigegeben; Markierung STUFE_2C gesetzt.

## STUFE 2c BESTANDEN: Empfänger startet von Hand (25.12.2026, ca. 20:50 Uhr; Protokoll: ergebnisse/geraet/stufe2c_2026-12-25_lauf1.log)
- dio_manager lässt sich außerhalb des Smartphone-Dienstes von Hand starten und läuft 70 s stabil; kein Speicherabbild.
- **Die Brücke findet alle Stellen in Mirkos dio_manager** (kein `image guard failed`): `[dio-bridge] listening=57343`, `stock display width=800`, `height=480`, `posting first StartAirPlay=1`, `prestarted stock receiver=1`, `AirPlayReceiverServerCreate status=0`, `[dio-property] handoff installed`, `DNSServiceRegister status=0`.
- Lauschende Ports: 5000 (IPv4 und IPv6) und 127.0.0.1:57343. dio_manager hat mdnsd selbst gestartet; nach dem Lauf beendet.
- Hook-Protokoll `/tmp/carplay_hook.log`: `stock210 pairing store ready; receiver readiness awaits guarded HTTP/media`, `[HOOK] lazy runtime init complete (constructor-free; first Cinemo boundary; …)`, Audio bleibt Werkszustand, `DECODER_OPTIMIZE … unsupported build, staying stock` (Zusatzfunktion, nicht nötig), `native QNX Screen cursor unavailable`.
- Kopplungsspeicher in /ramdisk/wcp2/pairing angelegt (`.owner`, `identity.v1`), am Ende gelöscht. Dauerhaft nichts geändert.
- Offen daraus: Anzeige meldet 800×480 (Werksvorgabe; das Display hat 1920×720).

## Stufe 2d vorbereitet (am Rechner geprüft, auf der Karte OHNE Markierung; wartet auf Mirkos Freigabe)
`stufe2d.sh` (Markierung `STUFE_2D`): Prüfungen 1–4, dann (5) Netzregeln nur vorbereiten und prüfen (Variante aus geltenden Regeln bestimmen, Kopie ohne `load anchor`, Regelblock eingesetzt, `pfctl -nvf` beider Fassungen, Regelanzahl gegen den Ist-Stand; bei Abweichung Abbruch ohne Start), (5b) dio_manager mit Zusatzmodul starten und auf `DNSServiceRegister status=0` warten (höchstens 40 s), (5c) Netzregeln mit Zusatz laden, Dienst im Einzelbetrieb starten, Anwahl nach 15 s (zweite nach 60 s, falls keine Verbindung), 150 s Laufzeit mit laufender Ausgabe beider Programme (E| Empfänger, D| Dienst), (5d) Dienst beenden, Kennzeichen entfernen, Werksregeln wieder laden und mit dem Stand vorher vergleichen, (6) dio_manager beenden, mdnsd beenden, Protokollauszüge, neue Speicherabbilder auf die Karte, Flüchtiges löschen. Probelauf mit nachgebauten Programmen: 9 Fälle (normal, mit Anwahl, Empfänger nicht bereit, Regelprüfung schlägt fehl, Regeln nach Rückbau abweichend, Absturz, Programm ignoriert Beenden, Kennzeichen bleibt) – jeweils ohne Reste, ohne geladene Zusatzregeln und ohne Zugangsdaten im Protokoll.
- 25.12., ca. 21:07 Uhr: Mirko hat Stufe 2d freigegeben; Markierung STUFE_2D gesetzt.

## Stufe 2d, Lauf 1 (25.12.2026) – Auswertung

Protokoll: `ergebnisse/geraet/stufe2d_2026-12-25_lauf1.log`.

- Netzregeln: Zusatz geladen (Rueckgabe 0), danach wieder 120 Regeln wie ab Werk.
- Bluetooth/iAP2: wie in Stufe 1 bis `WirelessCarPlayUpdate status=Available`, WLAN-Daten gesendet (Kanal 11).
  Das iPhone hat sich danach ins MMI-WLAN eingebucht (Rueckmeldung Mirko) und die Anmeldeseite des
  Hotspot-Anbieters angezeigt.
- Empfaenger: lauscht auf 5000 und 127.0.0.1:57343, aber jede START-Anfrage des Dienstes wurde nach
  rund 6 s abgelehnt (`receiver bridge rejected operation 1: 1` = "nicht bereit"), sechs Versuche.
  Danach `CarPlay DNS-SD discovery timed out`. Kein Absturz, keine Speicherabbilder.
- Rueckbau vollstaendig (Zusatzplaetze wie vorher, Netzregeln wie vorher, dio_manager und mdnsd beendet).

Stand der Ursachensuche: `bridge_start` wartet 60 x 100 ms auf fuenf Bedingungen (Eigenschafts-Uebergabe,
`carplay_wireless_receiver_ready`, Bonjour-Port 5000, Bonjour-Anmeldung, `/info` mit den noetigen Merkmalen).
Welche fehlt, steht im Protokoll nicht. Geprueft und ausgeschlossen: alle 34 per Namen gesuchten Funktionen
des Zusatzmoduls gibt es in Mirkos libairplay/dio_manager; `HTTPServerCreate`, `HTTPServerSetDispatchQueue`
und `AirPlayGetFeatures` laufen in libairplay ueber die Sprungtabelle (abfangbar).

Vorbereitet fuer Lauf 2 (auf der Karte, Kennzeichen `STUFE_2D` gesetzt):

- `bridge.c`: am Ende von `bridge_start` drei Diagnosezeilen `start not ready mask/fresh/bonjour`
  (Maske: 1 Uebergabe, 2 Zusatzmodul bereit, 4 Port, 8 Bonjour, 16 /info; 31 = alles erfuellt).
  Neu gebaut: `libcarplay_hook.stufe2.so` 3490460 B, sha256 650ec199...e077 (`stufe2.lst` angepasst).
- `stufe2c.sh`/`stufe2d.sh`: legen fuer den Lauf `/tmp/carplay_verbose` an (fluechtig, wird wieder entfernt),
  damit das Zusatzmodul ausfuehrlich protokolliert; es werden nur die neuen Zeilen von
  `/tmp/carplay_hook.log` uebernommen (hoechstens 500), Adressen und Namen maskiert. Im Pruefstand getestet
  (2c: 2 Faelle, 2d: 2 Faelle; keine Reste, keine Lecks).
- Die Anmeldeseite des Hotspot-Anbieters ist ein eigener Punkt (Lukas Vorkehrung an der Adressvergabe);
  sie wird erst angefasst, wenn der Empfaenger die START-Anfrage annimmt.

## Stufe 2d, Lauf 2 (25.12.2026) – Ursache der Ablehnung gefunden

Protokoll: `ergebnisse/geraet/stufe2d_2026-12-25_lauf2.log`. Rueckbau wieder vollstaendig, kein Speicherabbild.

- `start not ready mask=13`: Uebergabe, Port und Bonjour erfuellt; es fehlen "Zusatzmodul bereit" und `/info`.
- Ausfuehrliches Protokoll: `stock receiver verified by installer profile (create=+0x6629c)` – das Profil passt.
  Bei der ersten `/info`-Abfrage: `wireless audio codecs=0x70000000` = nur Opus, kein AAC.
  `cp_advertisement_info` bricht dann ab (`if(!(codecs&CP_AUDIO_AAC))goto failed`) und setzt
  `advertisement_failed` dauerhaft – deshalb jede weitere START-Anfrage "nicht bereit".
- Grund: Lukas AAC-Dekoder (`hook/audio/aac_bridge.c`) nutzt Cinemo (`CinemoCreateAudioCodec` usw. aus
  libNmeSDK). **Im MHI2 gibt es kein Cinemo**: keine libNme*-Datei im Abbild, dio_manager bindet stattdessen
  libnvaudio, libnvss_video, libiap2client. Ebenfalls nicht vorhanden: `CinemoCreateIAP`, `ICinemoIAP_*`,
  `NmeTransport::Send/Recv`, `NmeIAP2Message` (betrifft die iAP2-Abgriffe des Zusatzmoduls).

Folgen / offene Arbeit:
- Ton ueber WLAN braucht auf MHI2 einen eigenen AAC-LC-Dekoder (z. B. fest eingebaut wie Opus, oder ueber
  die vorhandenen Tegra-/QNX-Bausteine). Noch nicht untersucht.
- Die iAP2-Abgriffe ueber Cinemo muessen fuer MHI2 auf libiap2client umgestellt oder abgeschaltet werden.

Vorbereitet fuer Lauf 3 (auf der Karte, Kennzeichen `STUFE_2D`):
- `stufe2d.sh`: `CP_WIRELESS_AUDIO=0` (Lukas Schalter fuer Einzeltests) – Sitzung ohne Ton, um zu sehen,
  ob Kopplung und Bild zustande kommen. Im Pruefstand 1 Fall, keine Reste.
- Zusatzmodul neu gebaut (sha256 5611d921...80c2): Diagnose `start not ready hook` (Bitmaske: 1 aktiv,
  2 Kopplungsspeicher, 4 HTTP-Server, 8 Warteschlange, 16 Annahme offen, 32 Ankuendigung ok, 64 Medien,
  128 Ankuendigungsfunktionen; 255 = alles) und zwei Warnzeilen an den Abbruchstellen der Ankuendigung.

## AAC-Dekoder fuer MHI2 – Untersuchung (25.12.2026, offline)

Befund im Abbild MU1438:
- Kein Cinemo. `libnvaudio.so` kann nur PCM (nvaudio_pcm_*). Die QNX-mmedia-Bausteine enthalten nur
  einen AAC-Parser, keinen AAC-Dekoder (Dekoder nur flac, vorbis).
- **`/mnt/app/root/lib-target/libnvmedia_audio.so`** (1,6 MB; braucht nur libnvos, libm, libc) enthaelt einen
  Software-Dekoder mit der Schnittstelle `NvMediaAudioDecoder{Create,ConfigSet,ConfigGet,Decode,Flush,Destroy}`.
  Android Auto (`/eso/bin/apps/gal`, Klasse `gal::CNvMediaAudioDecoder`, Texte `AUDIO_AAC_LC`) nutzt genau
  diesen Baustein fuer AAC-LC. Der Pfad liegt schon im Bibliothekspfad von dio_manager.
- Aufruf, aus `gal` (0x1e7cb8, 0x1e7f70, 0x1e8094) und der Bibliothek zurueckgelesen:
  - `dec = NvMediaAudioDecoderCreate(4)` (4 = AAC; Tabelle mit 6 Codecs).
  - Einstellblock 0x64 Byte, genullt; +0x28 Objekttyp (2 = LC; gal laesst auch 5 und 29 zu),
    +0x2c = 0x40 (Bedeutung offen), +0x30 Abtastraten-Index, +0x40 Kanalanordnung;
    `NvMediaAudioDecoderConfigSet(dec, block)`.
  - `NvMediaAudioDecoderDecode(dec, ein, &einLaenge, aus, &ausLaenge, block)` – einLaenge: vorher Rest,
    nachher verbraucht; ausLaenge: vorher Platz, nachher erzeugt; Rueckgabe 0 = ok; Schleife bis Eingabe leer.
- Offen: Ausgabeformat (vermutlich 16 Bit verschachtelt), Bedeutung von +0x2c, Verhalten bei 48 kHz,
  wo libnvos.so liegt (nicht im App-Abbild, also im Startabbild).

Weg:
1. Kleines Pruefprogramm (QNX-gcc), per Skript von der Karte gestartet, nur lesend: laedt die Bibliothek,
   dekodiert einige AAC-LC-Testrahmen (44,1 und 48 kHz) und schreibt Laenge/Pegel ins Protokoll.
2. Wenn das klappt: MHI2-Variante von `hook/audio/aac_bridge.c` mit gleicher Tabelle (`spa_aac_codec_api`),
   die statt Cinemo diese Bibliothek nutzt.
3. Ersatzweg, falls nicht: AAC-LC-Dekoder fest einbauen (wie Opus), z. B. Festkomma-Dekoder.

Nachtrag 25.12.2026, 22:30: Dekoderprobe in den Lauf 3 von Stufe 2d aufgenommen (Abschnitt 7 in `stufe2d.sh`).
`werkzeug/nvaac_probe.c` + `nvaac_daten.h` (je 12 AAC-LC-Rahmen 44,1 und 48 kHz, links 1000 Hz, rechts 440 Hz,
mit ffmpeg erzeugt); gebaut ueber `bauen_mhi2.sh` als `paket/stufe2/nvaac_probe` (in `stufe2.lst`).
Das Programm laeuft als eigener Prozess nach dem Rueckbau, laedt `libnvmedia_audio.so`, dekodiert drei
Durchgaenge und schreibt je Rahmen Rueckgabe, verbrauchte/erzeugte Bytes, Spitzenpegel und Nulldurchgaenge
(erwartet bei 16 Bit Stereo: 4096 Byte je Rahmen, k0 rund 46/43 Wechsel, k1 rund 20/19). Eigene Abbruchzeit 20 s,
Skript bricht nach 30 s ab. Auf dem Mac mit einer Ersatzbibliothek geprueft; Skript im Pruefstand 4 Faelle
(ok, haengt, nicht in Liste, ohne Programm), keine Reste.

## Stufe 2d, Lauf 3 (25.12.2026) – erste Wireless-CarPlay-Sitzung, Dekoder geprueft

Protokoll: `ergebnisse/geraet/stufe2d_2026-12-25_lauf3.log` (ohne Ton, `CP_WIRELESS_AUDIO=0`).

- `AirPlay /info ready on port=5000`, START angenommen, Kopplung gespeichert (Datei `peer-...` im fluechtigen
  Kopplungsordner), drei SETUP-Schritte ohne Fehler.
- iAP2 ueber WLAN: `iAPChannel DataStream 130 phone connected`, vom Dienst authentifiziert, danach Bluetooth-RFCOMM
  planmaessig getrennt, Zustand `Streaming`.
- Bildstrom 110: 66 Messzeilen ueber gut 2 Minuten, rund 28–31 Bilder/s, 0,4–2,8 Mbit/s, entschluesselt.
  Ob das Bild am MMI zu sehen war, ist noch offen (Rueckmeldung Mirko fehlt). Das iPhone hat seine
  CarPlay-Automationen gestartet; Ton blieb erwartungsgemaess am iPhone.
- Rueckbau vollstaendig, kein Speicherabbild. `stop generation 3 ... rejected operation 2: 3` beim Beenden
  (laufende Sitzung verzoegert den Stopp) ist erwartetes Verhalten des Testablaufs.
- Bereinigt: Der Dateiname der Kopplung (Kennung des iPhones) stand im Protokoll; in Projekt- und Kartenkopie
  entfernt, Skript maskiert ihn jetzt.

Dekoderprobe (`libnvmedia_audio.so`, /lib/libnvos.so vorhanden): **funktioniert**.
- 44,1 und 48 kHz: jeder Rahmen rc=0, Eingabe vollstaendig verbraucht, 4096 Byte Ausgabe = 1024 Abtastwerte,
  16 Bit, Stereo verschachtelt, links/rechts richtig (46/20 bzw. 42/19 Nulldurchgaenge), Pegel wie erzeugt.
- Erster Rahmen leise (Einschwingen), kein Vorlauf-Verzug in der Ausgabemenge.
- Einstellwert +0x2c ohne Einfluss. Nach dem Dekodieren traegt der Block ein: +00 Kanaele, +04 und +34
  Abtastrate, +10 = 0x400 Rahmenlaenge.
- `Flush` liefert keinen Rueckgabewert (void).

Naechster Schritt: MHI2-Variante von `hook/audio/aac_bridge.c` ueber diese Bibliothek, dann Lauf mit Ton.

Nachtrag 25.12.2026, 22:50 – Ton fuer Lauf 4 vorbereitet:
- `hook/audio/aac_bridge_mhi2.inc` (neu) + Umschaltung in `aac_bridge.c` bei `CARPLAY_TARGET_MHI2_K3346`:
  gleiche Tabelle `spa_aac_codec_api`, Dekodierung ueber `libnvmedia_audio.so` (nur AAC-LC, 1–2 Kanaele).
  Auf dem Mac gegen eine Ersatzbibliothek geprueft (Anlegen, S16, zu kleiner Ausgabepuffer, Float, Flush,
  falscher Objekttyp). Mit dem echten Dekoder im Zusatzmodul noch nicht gelaufen.
- Zusatzmodul neu gebaut (3490300 B, siehe `stufe2.lst`); enthaelt keine Cinemo-AAC-Aufrufe mehr.
- `stufe2d.sh`: `CP_WIRELESS_AUDIO=0` wieder entfernt (Ton an); Kopplungsdateiname wird maskiert.
- Offen: ob der Tonweg hinter dem Dekoder (Ausgabe an das Audiosystem) auf MHI2 passt, zeigt erst der Lauf.

## Stufe 2d, Lauf 4 (25.12.2026) – Sitzung mit Ton

Protokoll: `ergebnisse/geraet/stufe2d_2026-12-25_lauf4.log`. Rueckbau vollstaendig, kein Speicherabbild.

- `wireless audio codecs=0x70c00000`: Opus und AAC 44,1/48 kHz – der Dekoder ueber `libnvmedia_audio.so`
  wird im Zusatzmodul angelegt (Probe beim Start erfolgreich).
- Sitzung wie in Lauf 3 (Kopplung, iAP2 ueber WLAN, Bildstrom 66 Messzeilen), zusaetzlich Tonstroeme:
  - Opus 48 kHz mono (Hinweiston): `stream stats ... resets=0 late_drops=0 gaps=0`.
  - `SETUP wireless audio stream type=102 (MainHigh AAC) fmt=0x800000` (AAC 48 kHz Stereo), `status=0`,
    bis zum Ende des Laufs keine Fehler- oder Warnzeile dazu.
- Beobachtung Mirko: iPhone zeigt Wiedergabe mit Ausgabe "CarPlay"; am MMI nichts zu hoeren, Quelle bleibt
  Bluetooth; Anzeige bleibt im Green Menu. Beides erwartet: Quellen- und Bildumschaltung macht die
  Bedienoberflaeche (Java-HMI-Teil, SI-Adapter), die im Testlauf nicht beteiligt ist.
- Nicht belegt: dass der AAC-Strom hoerbar richtig ausgegeben wuerde (keine Statistikzeile vor Laufende,
  keine Hoerprobe).

Stand: Empfaengerseite fuer Bild und Ton laeuft auf MHI2 im fluechtigen Test. Naechster Block ist die
Anbindung an die Bedienoberflaeche (Smartphone-Dienst/SI-Adapter, Java-HMI: Sitzung melden, Bild- und
Tonquelle umschalten, Anwahl ausloesen) – das sind erstmals dauerhafte Aenderungen und braucht Plan,
Rueckweg und Freigabe. Daneben offen: Anzeige meldet 800x480, Anmeldeseite des Hotspot-Anbieters,
dauerhafte Geraetekennung/Kopplungsspeicher, fester WLAN-Kanal.

## Stufe 3 (Anbindung an die Bedienoberflaeche, Dauerbetrieb) – Beginn 25.12.2026, 23:30 Uhr

Auftrag Mirko: "Baue es fertig", zuerst mit Original-Aufloesung 800x480; 1920x720 erst, wenn alles laeuft.

Bestandsaufnahme (Agentenbericht, Kernpunkte von mir nachgeprueft):
- Smartphone-Dienst (SI) wird vom Dienstverwalter gestartet (`framework.json`: exec `./bin/apps/smartphone_integrator`,
  `servicemgr` mit `wd_period` 10000, `dsistartup.json` init/run). Ein Beenden im laufenden Betrieb kann den
  Waechter ausloesen – ein fluechtiger Test durch Abschiessen des SI ist deshalb kein sicherer Weg.
- Lukas Weg: `si_startup` ersetzt das SI-Programm und startet den angepassten SI mit `libsi_adapter.so`;
  der SI startet dann `carplay_startup.sh` statt `dio_manager` (CarPlay-Abschnitt in `smartphone_integrator.json`).
- Java-Teil ist nicht portiert und fuer die Grundfunktion vermutlich nicht noetig (unbelegt); `lsd.sh` haengt
  Jars aus `lsd/jars/` selbst an.
- Angepasster SI am Rechner erzeugt: `werkzeug/baue_si_kandidat.sh` -> `paket/stufe3/smartphone_integrator.wcp`
  (Patcher meldet `patched`, abi 3; USB-Re-Arm wird nicht angewendet). Alle Werte nur statisch hergeleitet,
  nie am Geraet gelaufen.

Sicherung gegen Fehlstart (neu, eigene Ergaenzung in `wireless/si/si_startup.c`, Schalter `SI_STARTUP_STOCK`):
- Der Starter fuehrt den angepassten SI nur aus, wenn `/mnt/persist/carplay/si_dauer` existiert oder die
  Einmal-Freigabe `/mnt/persist/carplay/si_einmal` geloescht werden konnte. Sonst – und wenn der Kandidat
  nicht startbar ist – startet er das Original aus `/mnt/app/root/si-wireless/stock/smartphone_integrator`.
- Folge: Nach jedem Neustart laeuft von selbst wieder das Original, solange keine Dauer-Freigabe gesetzt ist.
- Am Rechner in 6 Faellen geprueft (ohne Freigabe, Einmal, danach, Dauer, Kandidat nicht startbar, Freigabe
  nicht loeschbar). Noch nicht fuer QNX gebaut.

Noch zu bauen: Hook-Fassung fuer den SI-Betrieb (Bruecke an, fester Profilpfad), Startskripte und
JSON-Abschnitt fuer MHI2, Einbau-/Rueckweg-Skript mit Trockenprobe, danach Autostart des Dienstes.

## Stufe 3a vorbereitet (25.12.2026, 23:25 Uhr) – auf der Karte OHNE Markierung, wartet auf Mirkos Freigabe

- `mod/wcp/stufe3a.sh` (Aktionen einbau, einmal, rueckweg, status), Markierungen `STUFE_3A_EINBAU`,
  `STUFE_3A_EINMAL`, `STUFE_3A_RUECKWEG`, `STUFE_3A_STATUS` in `custom.sh` (Rueckweg hat Vorrang).
- Paket `paket/stufe3/`: `si_startup` (9876 B, mit Rueckfall-Sicherung und Schalter "ohne WLAN"),
  `libsi_adapter.so`, `smartphone_integrator.wcp` (angepasst), `smartphone_integrator.stock` (Original aus der
  Sicherung, sha256 dabdac3f...ccf7), `stufe3.lst`.
- Einbau aendert dauerhaft: `/mnt/app/eso/bin/apps/smartphone_integrator` (wird der Starter) und legt
  `/mnt/app/root/si-wireless/{smartphone_integrator,libsi_adapter.so,stock/smartphone_integrator}` an.
  Sicherung des Originals auf der Karte (`sicherung_geraet/smartphone_integrator.stock`) und im Ordner `stock`.
- Freigaben liegen in `/mnt/persist/carplay/` (`si_einmal`, `si_ohne_wlan`, `si_dauer`).
- Im Pruefstand 7 Ablaeufe / 19 Aufrufe (Normalweg hin und zurueck, doppelter Einbau/Rueckweg, beschaedigte
  Karte, unbekanntes SI-Programm, veraendertes Zusatzteil, Rueckweg aus der Kartensicherung): wie beabsichtigt,
  keine Reste. Nicht pruefbar im Pruefstand: Schreibschutz-Faelle (dort mit vollen Rechten gelaufen).
- Nicht belegt: ob der Dienstverwalter des MMI den SI auch dann als gestartet anerkennt, wenn er ueber den
  Starter und aus einem anderen Ordner laeuft. Genau das prueft der erste Schritt (Einbau ohne Freigabe).

Geplante Reihenfolge am Geraet:
1. `STUFE_3A_EINBAU`, Neustart, `STUFE_3A_STATUS`: laeuft der Original-SI ueber den Starter, geht alles wie vorher?
2. `STUFE_3A_EINMAL`, Neustart, `STUFE_3A_STATUS`: laeuft der angepasste SI mit Adapter stabil (ohne WLAN-Geraete)?
3. Danach: Hook-Fassung und Startskripte fuer den SI-Betrieb, JSON-Abschnitt, Dienst-Autostart.

## Stufe 3a Einbau am Geraet (25.12.2026, ca. 23:30 Uhr; Protokoll: ergebnisse/geraet/stufe3a_einbau_2026-12-25.log)

- Vorher ORIGINAL, 276 MB frei auf /mnt/app; Sicherung auf der Karte geprueft; Zusatzdateien angelegt und
  geprueft; nachher STARTER; keine Freigabe gesetzt. Meldung "EINGEBAUT".
- Rueckmeldung Mirko nach dem Neustart: "es scheint alles zu funktionieren". Ob der Original-SI dabei ueber
  den Starter lief, zeigt erst der Statuslauf (Markierung `STUFE_3A_STATUS` gesetzt, nur lesend).
- Geraetezustand jetzt: btstack geaendert (Stufe 1b), SI-Programm = Starter, Original in
  `/mnt/app/root/si-wireless/stock/` und auf der Karte. Rueckweg: `STUFE_3A_RUECKWEG`.

Nachtrag 25.12.2026, 23:45: `bauen_mhi2.sh` baut jetzt eine dritte Hook-Fassung `build/wireless_si/`
(Bruecke an, Profil am festen Ort `/mnt/app/root/hooks/airplay210.profile`, AAC ueber libnvmedia_audio) fuer den
Betrieb ueber den Smartphone-Dienst. Noch nicht ins Paket uebernommen, nicht am Geraet.
Naechste Arbeit am Rechner: `carplay_startup.sh`/`carplay.env`/`dio_owner_exec`/`wireless_si_runtime.sh` und
`carplay_child_mhi2_k3346.json` fuer MHI2 durchgehen (Pfade, fehlende Werkzeuge der Geraete-ksh, /tmp ohne
Umbenennen), `wireless_carplay.env` in `/mnt/persist/carplay` erzeugen lassen, Einbau-/Rueckweg-Skript Stufe 3b.

## Stufe 3b: Durchsicht der Startkette und des Codex-Pakets (26.12.2026, ca. 0:50 Uhr)

Parallel hat Codex ein Offline-Paket fuer Stufe 3b gebaut: `qnx-dev/build/stufe3b-offline-20261226-000432/`
(`Bericht.md`, `paket/`, 27 Hosttests laut Bericht; nicht auf Karte oder MMI). Hinweisdatei:
`FORTSETZUNG_STUFE3B_CODEX_20261226.md`. Ich habe es noch nicht uebernommen, nur stichprobenartig gelesen.

Agentenbericht zur Startkette (Kernpunkte, die ich selbst nachgesehen habe, sind markiert):
- Kette im Dauerbetrieb: Autostart -> `wireless_si_runtime.sh` -> `wireless_autoconf` (env-Datei) ->
  `wireless_runtime` (ueberwacht mdnsd und `wireless-daemon`). Der SI startet nur `carplay_startup.sh`
  (JSON-Kind) -> `dio_owner_exec` -> `dio_manager` mit Hook. Dienst und Adapter sprechen ueber
  `/tmp/carplay_si_control.sock` (lief noch nie am Geraet).
- Geaenderte Originale waeren: `/mnt/system/etc/eso/production/smartphone_integrator.json` (Systempartition,
  enthaelt #-Kommentare), spaeter pf-Dateien `/mnt/system/etc/pf{,.ecm0,.mlan0,.ppp0}.conf` und `boot.sh`.
  Lukas Einhaengestelle `startup.sh &` gibt es auf MHI2 nicht.
- `install_si_wireless.sh` ist auf MHI2 nicht verwendbar (openssl/cmp, ersetzt pf-Dateien komplett).

Zwei Maengel im Codex-Paket, vor einer Verwendung zu beheben (beide von mir im Paket nachgesehen):
- A. Identitaet: `wireless_si_runtime.sh` ruft `wireless-daemon --check-config` mit
  `IPL_CONFIG_DIR_DIO_MANAGER=/etc/eso/production`; dort fehlt auf MHI2 `iap2.accessoryIdentification`
  (Befund aus Stufe 1c). Es braucht eine private `dio_manager.json` nur fuer den Dienst und
  `CP_MODEL/CP_HARDWARE/CP_SERIAL` wie in `stufe2d.sh`.
- B. `wireless_config_mhi2.sh` Z. 37 nutzt `printf | tr` (am Geraet nie belegt) und Z. 49 `[ \t]` in sed
  (trifft keinen Tabulator). Ersatz: reine ksh-Expansion und echtes Tab wie in `stufe2d.sh`.
- Ausserdem: `printf` in `carplay_cleanup.sh:49` und `carplay_startup.sh:76`; `CP_WIFI_INTERNET_CACHE`
  muss nach `/ramdisk` (Umbenennen in /tmp geht nicht).

Empfohlene kleinste Teilmenge fuer den ersten SI-gesteuerten Versuch (Einschaetzung): JSON-Aenderung, Hook,
Profil, `carplay.env`, startup/processes/cleanup, `dio_owner_exec`, `wireless_runtime`, `wireless-daemon`,
`wireless_autoconf` mit Kanalhelfer, Identitaetsdatei; Dienst und pf-Regeln zunaechst fluechtig per
SD-Skript nach dem Hochfahren, noch kein Autostart. Reihenfolge bleibt: erst `STUFE_3A_STATUS`, dann
Einmal-Freigabe ohne WLAN, dann 3b.

## Stufe 3b: berichtigte Kopie des Codex-Pakets (26.12.2026, ca. 1:00 Uhr) – nur am Rechner

Kopie nach `arbeit/installer_mhi2/paket/stufe3b/` (Original unter `qnx-dev/build/stufe3b-offline-…` unveraendert).
Geaendert in der Kopie:
- `hooks/wireless_config_mhi2.sh`: Kanal ohne `printf`/`tr` (reine Shell-Expansion, nur Ziffern), sed mit
  echten Tabulatoren; Kommentarzeilen mit "Channel" werden uebergangen. Am Rechner geprueft: Tab-eingerueckte
  Zeile `Channel=0,3` wird zu `Channel=11,3`; `Channel = 6 , 0` bleibt.
- `hooks/dio_manager.json` (neu): Identitaet wie im Lauf Stufe 2d. `hooks/wireless_si_runtime.sh` setzt nur
  fuer den Dienst `IPL_CONFIG_DIR` und `IPL_CONFIG_DIR_DIO_MANAGER` auf den Hooks-Ordner, dazu
  `CP_MODEL/CP_HARDWARE/CP_SERIAL` wie im Test und `CP_WIFI_INTERNET_CACHE` nach `/ramdisk/var/run`.
  Die Pruefung auf `framework.json` entfaellt (im Test lag dort auch keine).
- `printf` in `carplay_cleanup.sh` und `carplay_startup.sh` durch `echo` ersetzt.
- `stufe3b.lst` neu berechnet (20 Eintraege). `SHA256SUMS` und `payload.json` sind NICHT nachgezogen (veraltet).
- Syntaxpruefung aller Skripte mit sh bestanden. Die 27 Hosttests von Codex habe ich nicht wiederholt.

Noch offen, bevor 3b auf die Karte darf:
- C. `stufe3b.sh` kopiert mit `cp -p` von der Karte. Unsere bisherigen Skripte setzen die Rechte nach dem
  Kopieren ausdruecklich (chmod), weil die Karte keine Unix-Rechte traegt. Ausfuehrbare Dateien im
  Hooks-Ordner brauchen ein ausdrueckliches chmod; Pruefung nach dem Kopieren ergaenzen.
- D. `stufe3b.sh` ist nicht in `custom.sh` eingehaengt; Einbau aendert `/mnt/system/...json` (mount -uw
  /mnt/system) – Ablauf und Rueckweg im eigenen Pruefstand mit der Geraete-ksh-nahen mksh nachstellen.
- E. Dienststart und Netzregeln fuer den ersten Versuch fluechtig per SD-Skript (aus stufe2d.sh ableiten,
  Dienst mit `CP_SI_CONTROL` statt standalone); `--clear-ie` beim Beenden.
- F. Unbelegt: SI-Socket in /tmp, Verhalten des angepassten SI, Umschalten von Bild und Ton ohne Java-Teil.
Reihenfolge am Geraet unveraendert: `STUFE_3A_STATUS` -> Einmal-Freigabe ohne WLAN -> 3b.

Nachtrag 26.12.2026, ca. 1:15 Uhr: Drei Konzepte unter `arbeit/konzepte/` (Displayaufloesung.md,
Stationstasten.md, VirtualCockpit_HUD.md), aus Agentenberichten, nur am Rechner. Wichtig fuer Stufe 3:
800x480 ist wahrscheinlich die Voreinstellung der Bruecke (Modus 0), die Oberflaeche wuerde 1024x480 liefern.
Mirko wollte "zuerst die Original-Aufloesung" – im SI-Betrieb bleiben vorhandene Werte der Oberflaeche erhalten;
beim ersten 3b-Lauf im Protokoll nachsehen, welche Groesse gilt. Fuer die Routenfuehrung beim ersten 3b-Lauf
eine Route starten (Hook-Protokoll maskieren: Strassen-/Zielnamen).

## Stufe 3b: Einbau-Skript berichtigt und geprueft (26.12.2026, ca. 1:30 Uhr) – nur am Rechner

Aenderungen an `paket/stufe3b/stufe3b.sh` (Kopie; Codex-Original unveraendert):
- `sha()` ohne `printf`; freier Platz ohne `tail`/`awk` (Leseschleife wie in Stufe 1b/3a).
- Nach dem Kopieren werden Rechte ausdruecklich gesetzt (Skripte und Programme 755, Daten 644, Ordner 755);
  kopiert wird ohne `-p`, weil die Karte keine Unix-Rechte traegt.
- Eine Kartensicherung aus einem frueheren Einbau wird angenommen, wenn sie das Original enthaelt
  (vorher brach ein zweiter Einbau nach einem Rueckweg ab).
- Rueckweg stellt die Werksdatei jetzt auch dann wieder her, wenn im Hooks-Ordner fremde oder veraenderte
  Dateien liegen; solche Dateien bleiben mit Hinweis stehen (vorher blockierten sie den ganzen Rueckweg).
- `stufe3b.lst` neu berechnet (20 Eintraege). Hook im Paket = Bau `build/wireless_si` (per cmp bestaetigt).

Pruefstand (Linux, dash, Ersatz-Pruefsummenprogramm; 8 Ablaeufe, 21 Aufrufe): Pruefung, Status, Einbau,
doppelter Einbau, Rueckweg, doppelter Rueckweg, erneuter Einbau; beschaedigtes Paket; unbekannte JSON;
gesetzte Freigabe; fehlende Stufe 3a; vorhandener Hooks-Ordner; fremde/veraenderte Hook-Dateien beim Rueckweg.
Ergebnis wie beabsichtigt, 11 ausfuehrbare Dateien nach dem Einbau. Nicht belegt: Verhalten der Geraete-ksh,
`mount -uw /mnt/system`, Schreibschutz- und Stromausfall-Faelle.

`mod/custom.sh` (nur im Projekt, NICHT auf der Karte): Markierungen `STUFE_3B_PRUEFUNG`, `STUFE_3B_EINBAU`,
`STUFE_3B_RUECKWEG`, `STUFE_3B_STATUS`; erwartet das Paket auf der Karte unter `mod/wcp/stufe3b/`.

Offen (Punkt E): fluechtiges Startskript `stufe3c.sh` fuer Dienst und Netzregeln im SI-Betrieb – noch nicht
gebaut. Ohne es bewirkt 3b allein noch keine drahtlose Sitzung.

## Stufe 3a Statuslauf (26.12.2026, ca. 9:40 Uhr; Protokoll: ergebnisse/geraet/stufe3a_status_2026-12-26.log)

- SI-Programm = Starter, alle drei Zusatzdateien gleich, keine Freigabe gesetzt.
- `/tmp/carplay_si_startup.log`: `si-startup: stock SI (not armed)`; laufender Prozess:
  `/mnt/app/root/si-wireless/stock/smartphone_integrator -sm-name smartphone_integrator -sm-id 353 … -sm-restart 0`,
  Prozessnummer wie in `/tmp/carplay_si.pid` (der Starter hat sich also per exec ersetzt).
- Belegt: Der Dienstverwalter akzeptiert den Original-SI ueber den Starter aus dem anderen Ordner; kein Neustart
  des Dienstes (`-sm-restart 0`). Mirko: MMI verhaelt sich wie vorher.
- Naechster Schritt (wartet auf Mirkos Ja): `STUFE_3A_EINMAL` – einmaliger Start des angepassten SI mit Adapter,
  ohne drahtlose Geraete; danach Neustart und Statuslauf.

## Stufe 3a Einmal-Freigabe: angepasster SI laeuft (26.12.2026, ca. 12:00 Uhr)

Protokolle: `ergebnisse/geraet/stufe3a_einmal_2026-12-26_lauf2.log`, `stufe3a_status_2026-12-26_lauf2.log`.
- Freigabe gesetzt (`si_einmal`, `si_ohne_wlan`), Neustart, Statuslauf ohne weiteren Neustart.
- `/tmp/carplay_si_startup.log`: `one-shot flag consumed`, `exec=/mnt/app/root/si-wireless/smartphone_integrator`,
  `[si-adapter] worker started`, `media-con-ctrl open, fd=7`, `SI layout: listener connect slot +0x14, 6 job slots`.
- Laufender Prozess: der angepasste SI, `-sm-restart 0` (kein Neustart durch den Dienstverwalter),
  kein neues Speicherabbild auf der Karte.
- `si_einmal` ist verbraucht; `si_ohne_wlan` liegt noch in `/mnt/persist/carplay` (ohne Wirkung, solange keine
  Freigabe gesetzt ist). Beim naechsten Start laeuft wieder das Original.
- Nicht belegt: Verhalten des angepassten SI bei CarPlay/Android Auto per Kabel (Rueckmeldung Mirko steht aus)
  und alles, was drahtlose Geraete betrifft (`CARPLAY_SI_HOOK_WIRELESS=0` in diesem Lauf).

## Stufe 3c und zweite Einmal-Freigabe vorbereitet (26.12.2026, ca. 12:45 Uhr) – nur am Rechner, nicht auf der Karte

- `mod/wcp/stufe3c.sh` (aus `stufe2d.sh` abgeleitet): prueft Voraussetzungen (btstack, Hotspot, kein Kabel-iPhone,
  Hooks-Ordner aus 3b vorhanden, angepasster SI laeuft), laedt die Netzregeln fluechtig, startet die eingebaute
  Startkette `hooks/wireless_si_runtime.sh` (bei Rueckgabe 75/76 bis zu 12 Neustarts), stoesst nach 25 s die
  Anwahl an, laeuft 180 s, beendet Dienst und waehrend des Laufs gestartete mdnsd, `--clear-ie`, Netzregeln zurueck,
  Vergleich vorher/nachher. Nimmt auf: Dienstprotokoll (W|), `/tmp/carplay_si_startup.log` (Adapter),
  `/tmp/carplay_wrapper.log`, Hook-Protokoll (ausfuehrlich), Systemprotokoll zu Touchpad/Knopf/CarPlay,
  neue Speicherabbilder. Blendet Adressen, Netzname/Passwort, Strassen-/Ziel-/Titelnamen und Kopplungskennung aus.
  `dio_manager` wird vom SI gestartet und von diesem Skript nicht beendet.
- `mod/wcp/stufe3a.sh`: neue Aktion `einmal_wlan` (entfernt `si_ohne_wlan`, setzt `si_einmal`).
- `mod/custom.sh`: Markierungen `STUFE_3A_EINMAL_WLAN`, `STUFE_3C`; Reihenfolge: 3B_*, 3A_RUECKWEG, 3A_EINBAU,
  3A_EINMAL, 3A_EINMAL_WLAN, 3C, 3A_STATUS, …
- Pruefstand: stufe3c 5 Faelle (laeuft; Original-SI; Startkette erst 75 dann laeuft; Startkette bricht ab;
  Hooks fehlen) – keine Reste, keine Lecks (nach Korrektur: Strassennamen im Dienstprotokoll werden ausgeblendet);
  stufe3a 7 Aufrufe mit `einmal_wlan`.
- Bleibt dauerhaft am Geraet nach einem 3c-Lauf: `/mnt/persist/carplay/wireless_carplay.env` (Geraetekonfiguration
  mit WLAN-Zugangsdaten, Modus 600) und der Kopplungsspeicher `/mnt/persist/carplay/pairing` – so vorgesehen.
- Nicht behandelt: Anmeldeseite des Hotspot-Anbieters (DHCP-Option 3), Autostart.
Geplante Folge am Geraet (wartet auf Mirkos Ja): `STUFE_3B_EINBAU` -> `STUFE_3A_EINMAL_WLAN` -> Neustart -> `STUFE_3C`.

## Stufe 3b eingebaut, erster SI-gesteuerter Lauf 3c (26.12.2026, ca. 12:25 Uhr)

Protokolle: `ergebnisse/geraet/stufe3b_einbau_2026-12-26.log`, `stufe3a_einmal_wlan_2026-12-26.log`,
`stufe3c_2026-12-26.log`; Foto von Mirko waehrend des Laufs.
- 3b: "EINGEBAUT" (JSON auf der Systempartition getauscht, Hooks-Ordner angelegt). `mount -uw /mnt/system` hat
  also funktioniert. Einmal-Freigabe mit WLAN gesetzt, Neustart.
- 3c: Voraussetzungen erfuellt, angepasster SI lief, Netzregeln geladen, Startkette lief, Bluetooth/iAP2 kam
  zustande; dann `[receiver-control] START generation 1: No such file or directory (os error 2)` in Schleife –
  der Dienst findet den Steuersocket `/tmp/carplay_si_control.sock` nicht. Kein dio_manager, keine Ports.
  Rueckbau vollstaendig (Zusatzplaetze wie vorher, 120 Regeln), keine Speicherabbilder.
- Ursache laut Adapterprotokoll: `[si-adapter] disabled at controller readiness (errno=0)`. Der Adapter wartet
  90 s auf `si_guard_ready` (Controller-Zeiger, Impl-Zeiger, Zustand == 0 bei `SI_L_IMPL_STATE` 0x88,
  registrierter Listener == Controller + `SI_L_CTRL_LISTENER` 0xdc, Dispatch-Eintrag) und gibt dann auf.
  Welche der statisch hergeleiteten Stellen nicht passt, steht nicht im Protokoll.
- Geraetezustand: btstack geaendert; SI-Programm = Starter (Original laeuft ohne Freigabe); 3b eingebaut
  (JSON = Stufe 3b, Hooks-Ordner); `/mnt/persist/carplay/wireless_carplay.env` vorhanden.

Vorbereitet: Adapter mit Diagnosezeile `ready diag t=…s ok=… ctrl=… impl=… state=… reg=… want=… vt=… disp=… want=…`
(nach 5 s und beim Aufgeben; nur Adressen im SI-Prozess, keine Personendaten). `paket/stufe3/libsi_adapter.so`
und `stufe3.lst` erneuert und auf die Karte kopiert (ohne Markierung). `stufe3a.sh einbau` tauscht bei
eingebautem Starter nur die abweichende Zusatzdatei. Folge am Geraet: `STUFE_3A_EINBAU` -> `STUFE_3A_EINMAL_WLAN`
-> Neustart -> mindestens 2 Minuten warten -> `STUFE_3A_STATUS`.

## Adapter-Bereitschaft: Ursache gefunden und berichtigt (26.12.2026, ca. 12:55 Uhr)

Protokoll: `ergebnisse/geraet/stufe3a_status_2026-12-26_lauf3_diag.log` (Diagnoselauf mit neuem Adapter).
- `ready diag t=5s ok=0x3f ctrl=0x207c40 impl=0x205d30 state=0 reg=0x207d18 want=0x207d1c … disp=0x165604 want=0x165604`,
  nach 90 s unveraendert. Alle Lesezugriffe gelangen, alles passt ausser dem Listener: registriert ist
  Controller+0xd8, erwartet war +0xdc.
- Fehler in `si_layout.h`: `SI_L_CTRL_LISTENER` war aus dem Thunk 0x165604 (`sub r0,r0,#0xdc`) abgeleitet. Der
  Thunk gehoert zum zweiten Vtable-Teil bei Listener+4; der Listener selbst liegt 4 Byte davor. Lukas Original hat
  denselben Thunk (#0xdc) und 0xd8. Berichtigt auf 0xd8.
- Damit am Geraet belegt: `controller_ptr`, `SI_L_CTRL_IMPL` 0xa6c, `SI_L_IMPL_STATE` 0x88 (Wert 0 = bereit),
  Registrierungstabelle, Dispatch-Eintrag. Weiter nur statisch: alle Felder von Datensatz, DP und Handler.
- `stufe3c.sh`: wartet jetzt bis zu 100 s auf `slot table published` im Adapterprotokoll und startet nichts, wenn
  der Adapter sich abschaltet oder nicht meldet (Pruefstand: bereit, spaet bereit, abgeschaltet, stumm – ok).
- Neuer Adapter in `paket/stufe3/` und auf der Karte (ohne Markierung). Folge am Geraet (wartet auf Mirkos Ja):
  `STUFE_3A_EINBAU` -> `STUFE_3A_EINMAL_WLAN` -> Neustart -> `STUFE_3C`. Dabei greifen die Eingriffe des Adapters
  (prepare, cleanup, connect, Geraetedatensatz) zum ersten Mal wirklich in den SI ein.

## ERSTE DRAHTLOSE CARPLAY-SITZUNG IN DER OBERFLAECHE (26.12.2026, ca. 13:00 Uhr; Lauf 2 von Stufe 3c)

Protokoll: `ergebnisse/geraet/stufe3c_2026-12-26_lauf2.log`. Rueckbau vollstaendig, kein Speicherabbild.
Rueckmeldung Mirko: CarPlay wurde angezeigt, Navi-Ansagen hoerbar, Musik nicht; Tonquelle wurde umgeschaltet
(drei CD-Symbole, "Unbekannt" im VC); Drehknopf reagiert, Touch-Flaeche nicht; beim erneuten Anwaehlen schwarz.
- Adapter: `slot table published`, SI startet `carplay_startup.sh`, `dio_manager` meldet Zustaende an den SI.
  Damit belegt: SI-Weg, Bild- und Quellenumschaltung OHNE Java-Teil. Kanal 1 (automatische Kanalwahl).
- Berichtigung der Konzepte: Die App-Liste kommt drahtlos an (54 Apps, Icons), ebenso Routenfuehrung
  (`FIRST RouteGuidance message`, Manoever mit Winkel/Strasse) – ohne Cinemo.
- Schwarzes Bild: passt zum Testende. Dienst beendet 00:04:22, Bildstrom abgebaut 00:04:28, neuer Aufbau (seq=8)
  00:04:31 ohne `110 screen socket` – das iPhone kommt nicht mehr durch, weil die Netzregeln schon zurueck sind.
- Musik: `type=102 AAC 48 kHz` zweimal aufgebaut (1. Strom nach 1 s vom iPhone beendet; 2. ab 00:02:49 bis
  Ende, ohne Statistik). AAC wird dekodiert (`queued_ms=256`). Ausgabeweg MHI2 (libairplay zurueckgelesen):
  Hauptton wartet auf HMI-Bestaetigung (`waitHMI2ACK`), Kanal per `get_audio_path`: 3 = TEL2, 4 = ANN4, sonst MPL5;
  Zweitton (101) = ANN3; Ausgabe ueber `nvaudio_pcm_*`, bei MPL5 mit `nvaudio_set_pcm_info`.
- "Unbekannt": `metadata rejected operation 8: 1` (254-mal); `now_playing.c` ist auf MHI2 nicht eingehaengt. Der
  Werks-dio_manager liest Titel aus PPS (`/ramdisk/pps/iap2`, sonst von mm-ipod gefuellt) -> spaeter nachruesten.
- Datenschutz: Manoevertexte (`desc="…"`) mit Strassennamen standen im Protokoll; in Projekt- und Kartenkopie
  entfernt, ebenso App-Namen; Filter in `stufe3c.sh` ergaenzt.

Vorbereitet fuer Lauf 3 (Karte, ohne Markierung):
- Messpunkte im Hook: `hook/audio/nvaudio_diag_mhi2.c` (open/configure/write/close je Kanal mit Spitzenpegel),
  `mhi2 prepare` (Stromart, Tonart, Ergebnis), `live` (Warteschlange alle 3 s), Bildgroesse an der Bruecke.
- `stufe3b.sh`: neue Aktion `aktualisieren` (tauscht nur abweichende Hook-Dateien einzeln), Markierung
  `STUFE_3B_AKTUALISIEREN`; Pruefstand 9 Aufrufe ok. `stufe3c.sh`: Laufzeit 7 min (vorher 3).

### Stufe 3c, Lauf 3 (26.12.2026) - kein Protokoll, aber Ursache fuer die drei CDs gefunden

- Beobachtung: weiter keine Musik; beim Druck auf Play springt das VC von BT auf drei CDs mit "Unbekannt" (mit Kabel: CarPlay-Logo). MMI und zurueck zu CarPlay funktioniert, solange das Skript laeuft; das schwarze Bild aus Lauf 2 kam also vom Testende. Beim Start erscheint nur kurz die Frage des MMI, ob CarPlay aktiviert werden soll.
- Protokoll: `stufe3c_letzter_lauf.log` auf der Karte war bytegleich mit Lauf 2. Lauf 3 wurde nicht gespeichert, weil das Protokoll erst nach dem Ende (420 s) kopiert wurde. Warum es dazu nicht kam, ist nicht belegt. Es gibt daher noch KEINE NVAUDIO-Messwerte vom Geraet.
- Ursache der drei CDs (aus der HMI, MU1438, zurueckuebersetzt; am Geraet noch nicht bestaetigt): Der Dienst startet CarPlay selbst (SI_ACTIVATE) und meldet "verbunden", waehrend das MMI noch fragt. `TMDeviceControl.ReadyForConnect.connectionStateConnected` springt dann direkt nach `ActivatingSubsystem`. `DeviceManager.confirmActivation` wird dabei uebergangen, `currentActiveDevice` ist noch leer, und `notifyAboutChange` meldet den Zustand ACTIVATING nicht weiter. Nur in diesem Zustand setzt `TerminalModeBapCombi` die Quelle CarPlay (37) im VC. Mit Kabel laeuft der Weg ueber die Bestaetigung (`Connecting`), dort klappt es.
- Abhilfe ohne neuen Programmcode: `auto=0` in `/mnt/persist/carplay/wireless_policy.conf`. SI lehnt den Selbststart ab, das iPhone bleibt gelistet, der Tipp am MMI loest `manual_connect` aus (vorhandener Test `test_si_controller.c`: bestanden). Die Datei liest nur unser Zusatz.
- Geaendert: `stufe3a.sh` (einmal_wlan schreibt `auto=0`, rueckweg loescht die Datei), `stufe3c.sh` (alle 30 s `stufe3c_zwischenstand.log` auf die Karte; Systemprotokoll-Suche mit `grep -e` statt `\|`, bisher immer 0 Treffer), `custom.sh` (altes Protokoll wird vor dem Lauf umbenannt).
- Offen: Musik (Messwerte fehlen), Titel im VC (dio_manager bekommt drahtlos keine Titelangaben).

### Stufe 3c, Lauf 4 (26.12.2026, ca. 13:48 Uhr) - Logo im VC da, Musik stumm: Ursache gefunden

Protokoll: `ergebnisse/geraet/stufe3c_2026-12-26_lauf4.log`. Rueckbau vollstaendig, kein Speicherabbild.
- `auto=0` wirkt: Selbststart abgelehnt, Tipp am MMI -> `manual HMI connect requested` -> Sitzung. Im VC jetzt das CarPlay-Logo mit "Wird geladen..." (Foto Mirko). Die Ursache der drei CDs ist damit am Geraet bestaetigt.
- Bildgroesse der HMI: 1024x480 (gemessen).
- Musik: MPL5 offen, ACK der HMI nach 6 ms, 48 kHz Stereo ohne Schreibfehler, aber Pegel 0. `gap_ms=359114` = gesamte Laufzeit: jedes AAC-Paket wurde vom Dekoder abgelehnt.
- Ursache (libnvmedia_audio.so): Decode (0x29f4) verlangt mindestens 0xc000 Byte Ausgabepuffer, der Hook gab 0x2000. Zudem liest Decode nach Flush (0x2930, Merkmal +0x4d) das naechste Paket als Einstellblock; ConfigSet muss folgen. Der Einzeltest `nvaac_probe` hatte 65536 Byte Puffer und kein Flush vor dem Ende, deshalb fiel es dort nicht auf.
- Behoben in `aac_bridge_mhi2.inc`. Nachbau des Dekoders mit denselben Regeln: alte Fassung scheitert beim ersten Paket, neue spielt durch, auch nach Zuruecksetzen. Neuer Zaehler `decode_errors` in der Zeile `live`.
- Titel: neu `wireless/receiver_bridge/now_playing_mhi2.inc`. Schreibt `/ramdisk/pps/iap2/nowplaying` wie der iAP2-Treiber und stoesst einmal den Leser im dio_manager an (0x155138 mit Manager+0x150, Empfaenger 5; Code-Vergleich vorher). Am Kabel macht das 0x139a2c nach der iAP2-Verbindung. Ob die HMI die Titel anzeigt, ist noch nicht am Geraet geprueft.
- `stufe3c.sh`: Attributzeilen des dio_manager (Titel, Rufnummern) werden aus dem Systemprotokoll entfernt, stattdessen nur Zaehler.
- Hook im Paket: 3495428 Byte, SHA-256 c22091649b91...

### MEILENSTEIN: Stufe 3c, Lauf 5 (26.12.2026, ca. 14:12 Uhr)

Rueckmeldung Mirko: "Wird angezeigt und Musik und Navi Ansage funktioniert". Damit laufen drahtlos in der Original-Oberflaeche:
Bild, Drehknopf, Musik, Navi-Ansagen, Anzeige im VC. Protokoll wird noch ausgewertet.
Naechster grosser Schritt: Betrieb ohne SD-Karte (Startkette, Netzregeln und Freigabe beim Hochfahren), mit Selbstabschaltung und geprueftem Rueckweg.
Nachtrag Mirko (14:14 Uhr): Siri funktioniert, VC wird korrekt angezeigt, Wechsel zwischen den Quellen funktioniert.
Auswertung Lauf 5 (`stufe3c_2026-12-26_lauf5_zwischenstand.log`; Lauf vom Benutzer vor Ablauf beendet, daher nur Zwischenstand): MPL5 46 Messungen, Spitzenpegel 16430 bis 24631, decode_errors=0, keine Luecken im Musikstrom. Siri ueber ANN4 + MIC2 (24 kHz). Titel: Objekt geschrieben, Leserstart=1, keine `operation 8`-Ablehnung mehr. 69 Schreibfehler (rc 4) nur beim Quellenwechsel kurz vor dem Schliessen.

## STUFE 4: Dauerbetrieb ohne SD-Karte (vorbereitet 26.12.2026, noch NICHT am Geraet)

Ablauf beim Hochfahren: neuer Starter (`si_startup`, 11216 Byte, sha ca4602bc...) zaehlt `/mnt/persist/carplay/si_versuche` hoch,
startet abgekoppelt `hooks/wireless_boot.sh` und dann den angepassten Smartphone-Dienst. Das Begleitskript
- wartet auf den Adapter, setzt nach 30 s stabilem Lauf den Zaehler auf 0,
- laedt die AirPlay-Netzregeln (`hooks/pf_airplay.conf`, nur Arbeitsspeicher) und prueft sie alle 30 s,
- haelt den Dienst am Laufen (5 Fehler -> 5 min Pause), weckt die iPhone-Suche (jede Minute, nach 10 min alle 2 min),
- begrenzt die Protokolle in /tmp auf 512 KB und beendet sich, wenn `si_dauer` fehlt.
Notausstieg: ab 4 Starts ohne stabilen Lauf, bei kaputtem oder nicht schreibbarem Zaehler startet das Original.
Weitere Aenderungen: Dienst waehlt bekannte iPhones trotz `auto=0` (`CP_DIAL_KNOWN_WITH_HMI_ADMISSION=1`, recovery.rs);
Kabel-CarPlay laeuft ohne Zusatzmodul (`carplay_startup.sh`), also mit dem Werks-dio_manager.
Zustimmung: Die HMI merkt sich die Bestaetigung (AutomaticDeviceActivator/LastModeTracker) und aktiviert danach selbst.
Markierungen: STUFE_4_EINBAU (3b aktualisieren + 3a dauer), STUFE_4_AUS (nur Freigabe weg), STUFE_4_STATUS (nur lesen, sammelt Protokolle).
Pruefstand: Starter 12 Faelle, Begleitskript 15, stufe3a dauer/aus/rueckweg 12, stufe3b alt->neu->rueckweg, custom.sh 5, stufe4.sh Filter - alle ok.
Offen/ungeprueft am Geraet: Verhalten nach Standby, zweites Telefon, Kabel-CarPlay im Dauerbetrieb, Dauer bis zur Verbindung.

### Stufe 4, Lauf 1 (26.12.2026)
Einbau vollstaendig (Zurueck-Taste waehrend des Laufs hat das Skript nicht abgebrochen). Selbststart, Zaehler, Dienst und
iPhone-Suche arbeiten. CarPlay erschien trotz Zustimmung nicht: Antippen -> Verbindung 31 s (Lauf 4/5: 8 s), die HMI bricht nach
14 s ab (TMDeviceControl CONNECTING_TIMEOUT). Danach meldet nvaudio ANN3 rc=4 (Ton nicht zugeteilt).
Wahrscheinliche Ursache: Das MMI laedt beim Hochfahren erst pf.conf, spaeter pf.ecm0.conf und loescht dabei den AirPlay-Zusatz
(Begleitprotokoll: zweimal geladen, 122->149 und 120->147); Kontrolle war nur alle 30 s.
Aenderung: Kontrolle in den ersten 10 min etwa alle 2 s, danach alle 5 s; Zeitangaben im Protokoll. Pruefstand: 1-2 s statt bis 30 s.
Modul neu gebaut (Rolle auf dem Bus, Felder fuer rgd_hook.jar, Zweifinger-Bus); ohne Oberflaechen-Zusatz wirkungslos.

## STUFE 5: Zusaetze der Audi-Oberflaeche (vorbereitet 26.12.2026, noch NICHT am Geraet)
Paket `paket/stufe5` (Skript stufe5.sh, Listen erzeugt `listen.py`). Fuenf Jars vor den Werksklassen:
- rgd_hook.jar, touch_cursor.jar, coverart_hook.jar: unveraendert aus top11r/mhi2-aug22-carplay k3346-v1.8.0 (private Nutzung erlaubt, geaenderte
  Fassungen nicht weitergeben). carplay_hooks.jar: wie dort, nur Merkmalliste erweitert. wcp_tasten.jar: eigene (arbeit/java/hmi_zusatz, bauen.sh).
- Navi im VC/HUD: unser Modul -> Bus 19810 -> rgd_hook.jar -> maneuver_render bzw. BAP. Fuer die Jar-Fassung angepasst: Rolle "mm-ipod",
  ausgelassene Felder ausdruecklich leeren, Spur-Verknuepfung. Pruefung mit Lukas lane_guidance_e2e: vorher 232 Abweichungen, jetzt 0 (632 Bilder).
- Zeiger: Ein Finger bewegt den Ring, Druck auf den Drehknopf klickt; zwei Finger schieben, blaettern und zoomen (eigener Bus 19813 im Modul).
- Tasten 1-8: tasten.conf -> /mnt/persist/carplay/tasten.conf; nur solange CarPlay vorn ist (ueberall=1 aendert das). Weg: 0x0121 + requestUI(4).
- Album-Cover: EVT_COVERART, Loeschen zusaetzlich als Typ 0x11. Kombi-Telefonkarte bleibt Werk (rgd_phone_off), CarPlay-Karte siehe naechster Abschnitt.
Notausstieg: lsd.sh ruft hmi_jars.sh; Zaehler hmi_versuche; Lebenszeichen /tmp/wcp_hmi_bereit aus PresetManager.initialize, hmi_waechter.sh bestaetigt nach 30 s.
Vor der ersten Bestaetigung genuegt 1 Fehlstart, danach 3 in Folge -> Oberflaeche startet wie ab Werk (Klassenpfad identisch geprueft).
Notgriff bei Fehlfunktion: MMI dreimal kurz nacheinander (jeweils unter 1 min) neu starten -> Werkszustand.
Markierungen: STUFE_5_EINBAU (vorher 3b aktualisieren), STUFE_5_TASTEN, STUFE_5_RUECKWEG; Zustand ueber STUFE_4_STATUS.
Die CarPlay-Karte im VC ist inzwischen Teil von Stufe 5 (siehe unten).

### CarPlay-Karte im Virtual Cockpit (ergaenzt 26.12.2026, ca. 15:20 Uhr; noch NICHT am Geraet)

- Weg: iPhone schickt ein zweites Bild (Strom 111, 1440x540, bis 30 B/s) -> `libcarplay_hook.so` (Lukas Drahtlos-Weg, Port 6031) -> 127.0.0.1:17111 -> `altscreen_render` (top11r, Hardware-Dekoder) -> Kombi. Welche Navi-App gezeigt wird, entscheidet das iPhone (Apple Karten oder Google Maps).
- Angepasst in `altscreen_av.c/.h` (Port 17111, Laenge niederwertig zuerst, SPS/PPS vor dem ersten Schluesselbild, jedes Byte vom Zeichner = neues Schluesselbild) und `altscreen_hook.c` (Sitzungsfelder MU1438: Adressfamilie +0x51, qosDisabled +0xc4; 1440x540 mit den auf K3346 erprobten sicheren Bereichen; Bruecke fuer die Merkdateien altscreen_small, _small_classic, _zoom, _viewareas, _peer). Adresse immer `/map`: Abbiegehinweise zeigt das Kombi selbst.
- Eingeschaltet wird nur ueber `carplay.env`, wenn altscreen_inject, der Zeichner und hmi_dauer vorhanden sind und `karte_aus` fehlt. Ohne Stufe 5 verhaelt sich das Modul wie bisher.
- Abschalten: Markierung STUFE_5_KARTE_AUS (wieder ein: STUFE_5_KARTE_AN), jeweils mit Neustart. Langer Druck auf das linke Lenkradrad wechselt nur die Anzeige (Audi-Karte/CarPlay-Karte), Drehen zoomt.
- Neues Modul 3501052 Byte, 7897a831...; stufe3b.lst und stufe5.lst passen dazu.
- Geprueft am Rechner: Bildweg gegen nachgebildeten Zeichner (140 Bilder, Neustart des Zeichners, Schluesselbild-Wunsch), Merkdateien, Einbau/Rueckweg, Startschutz, Zeichner-Abstuerze, Schalterstellungen. NICHT geprueft: ob das iPhone den zweiten Strom drahtlos oeffnet, ob zwei Dekoder zugleich laufen, WLAN-Reserve fuer beide Bilder.

- 26.12.2026, 15:27 Uhr: STUFE_5_EINBAU nach Freigabe durch Mirko auf der Karte gesetzt (laeuft beim zweiten Skriptstart, nach STUFE_4_EINBAU).

### Erneute Rueckfrage und "nur Bluetooth" (26.12.2026, ca. 16:55 Uhr)

- Beobachtung Mirko, noch mit der ersten Fassung von Stufe 4 (Karte war seit 14:26 nicht im MMI): einmal Rueckfrage, danach CarPlay ok; beim naechsten Mal kein CarPlay, Ton nur ueber Bluetooth. Protokolle dazu gibt es nicht.
- Belegt aus den HMI-Klassen (MU1438, TMDeviceControl/AutomaticDeviceActivator): Zustimmung wird immer gespeichert, danach verbindet die HMI beim Erkennen des Telefons selbst. Sie wartet 14 s auf "verbunden" und 10 s auf "gestartet"; danach Abbruch ohne neuen Versuch. Kommt "gestartet" spaeter (Lauf 1: 31 s), wird es verworfen: das iPhone sendet, die HMI bleibt bei Bluetooth.
- Belegt: Status 6 (FAILED_NO_CARPLAY_DEVICE) loescht die gespeicherte Zustimmung. Vermutung: der Smartphone-Dienst meldet ihn nach einem missglueckten Start, daher die erneute Frage. Nicht am Geraet gemessen.
- Neu in Stufe 5: `wcp_frist.jar` (`arbeit/java/hmi_zusatz/frist.py`), drei Klassen mit geaenderten Zahlen: beide Wartezeiten 45 s, Status 6 loescht die Zustimmung nicht mehr. Gilt auch fuer Kabel und Android Auto (dort nur laengeres Warten im Fehlerfall). Verweise und Klassenvergleich geprueft, Einbau/Rueckweg/Startschutz im Pruefstand mit sechs Jars ok.
- STUFE_4_EINBAU ist nicht mehr noetig: STUFE_5_EINBAU tauscht dieselben Dateien, der Starter ist schon die neue Fassung. STUFE_5_EINBAU liegt als `.wartet` auf der Karte, bis Mirko der Ergaenzung zustimmt.
- 26.12.2026, 16:43 Uhr: Mirko hat der Ergaenzung zugestimmt ("ja alles auf die karte"). STUFE_5_EINBAU gesetzt, STUFE_4_EINBAU auf .nicht_noetig umbenannt, STUFE_4_STATUS bleibt fuer den zweiten Lauf.

### Stufe 5 am Geraet, Lauf 1 (26.12.2026, ca. 16:50 bis 17:20 Uhr)

- Einbau vollstaendig, Oberflaeche nach 25 s da, Startschutz bestaetigt. Belegt durch Fotos und Protokoll: CarPlay-Karte im VC in grosser und kleiner (Sport-)Ansicht, 8700 Bilder ohne Verlust; Album-Cover; Quelle "Wiedergabe von Apple CarPlay"; Netzregeln standen 11 s nach dem Zuruecksetzen wieder. Tasten 1-8 starten die Apps (Protokoll), Zeiger wurde gezeichnet (Protokoll), Abbiegehinweise liefen auf der Fahrt. Ton ohne Schreibfehler am Ende. Rueckmeldung zu Zeiger, Wischen und HUD steht aus.
- Fehler: Zoom ohne Wirkung, Massstab "0m", Sprung zur Audi-Karte.
- Ursache Zoom: rgd_hook.jar zaehlt den Zoom der Audi-Karte (onMagnificationChanged); die aendert ihn hier nicht. Die Walze selbst kommt an (Tastatur 4, Geber 40, Schritte +1/-1).
- Ursache Sprung: jedes Mal langer Druck auf die Walze (Taste 40, Zustand 3 nach 0,8 s) = eingebaute Umschaltung.
- Neu: `wcp_karte.jar` (`arbeit/java/hmi_zusatz/karte/`), steht im Klassenpfad vor rgd_hook.jar. Zoom direkt aus dem BAP-Auftrag MapScale, ersatzweise aus der Walze; Massstab wird bei CarPlay-Karte ausgeblendet (wie bei Luka); langer Druck ohne Wirkung (`/mnt/app/altscreen_toggle_key` = "-1 -1"). Drehrichtung umkehrbar: `zoom_umkehren=1` in tasten.conf.
- Geprueft am Rechner: 13 Faelle Kombikarte, Verweise 0 offen, Einbau/Aktualisieren/Rueckweg/Startschutz. Nicht am Geraet: Drehrichtung, ob das Kombi den BAP-Auftrag schickt, ob das iPhone den Zoom ausfuehrt.
- Protokollfilter: turnTo= (Strassennamen) wird jetzt ausgeblendet; vorhandene Kopien bereinigt.
- Rueckmeldung Mirko 17:34 Uhr: der Wechsel zur Audi-Karte passiert beim Drehen nach oben und unten. Im Protokoll (nur Ende der Fahrt) folgt auf das Drehen jedes Mal "Taste 40 gedrueckt", nach 0,8 s lang, geloest erst nach 6 bis 15 s; Drehschritte ohne Taste wechselten die Ansicht nicht. Die Korrektur deckt beides ab: Taste ohne Wirkung, Drehen geht nicht mehr an die Audi-Karte. stufe4.sh schreibt Walze und Ansichtswechsel jetzt lueckenlos mit.
- Rueckmeldung Mirko 17:34 Uhr: Abbiegepfeile usw. funktionieren im MMI, im VC und im HUD.
- Rueckmeldung Mirko 17:35 Uhr: Zeiger (Cursor) funktioniert.

### Stufe 5 am Geraet, Lauf 2 mit wcp_karte.jar (26.12.2026, ca. 17:47 bis 18:05 Uhr)

- Einbau vollstaendig, Start bestaetigt (Zaehler 0). Rueckmeldung Mirko: CarPlay startet sehr schnell von selbst, keine Nachfrage (ein Start); Zoom mit der Walze geht; Zwei-Finger-Gesten gehen.
- Zoom laeuft ueber den BAP-Auftrag des Kombis (alle rund 0,65 s ein Schritt), nicht ueber den Ersatzweg Walze.
- OFFEN: Mirko sieht beim Drehen weiterhin den Sprung zum Audi-Navi ("nicht verfuegbar"). Im Protokoll bleibt die Ansicht auf 81 (CarPlay-Karte), der lange Druck schaltet nicht mehr um, das Kartenbild laeuft weiter. Die bisherige Erklaerung (langer Druck) reicht also nicht. Nicht mitgeschrieben wird bisher, was das Kombi ueber BAP zur Sichtbarkeit der Karte meldet (setMapVisibility / lvdsMapVisible) und ob das MMI selbst die Ansicht wechselt.
- Ergaenzung 18:09 Uhr: es springt das VC, ein paar Sekunden nach dem ersten Zoomen.
- URSACHE gefunden: der Zoomauftrag (BAP MapScale SetGet) bekommt keine Antwort. `CombiBAPListener.updateMapScale()` sendet nur, wenn die Audi-Karte einen Massstab geliefert hat (`mapScale != null`); das ist bei verdeckter Karte nie der Fall. Das Kombi wiederholt denselben Auftrag fuenfmal im Abstand von 0,65 s (Protokoll: 125,694 / 126,342 / 127,006 / 127,659 / 128,334 s, noch einmal ab 150,639 s) und haelt danach die Navigation fuer nicht verfuegbar. Erklaert auch Lauf 1.
- Neu in wcp_karte.jar: auf jeden Zoomauftrag bei CarPlay-Karte antwortet `Kombikarte.antwort()` selbst (offener SetGet wird auch bei gleichem Inhalt gesendet, `BAPFunctionPropertyFSG.statusREQ`). Nebenwirkung: kein mehrfaches Zoomen mehr durch Wiederholungen. Zusaetzlich Protokoll "Kombi meldet: Karte=...". Am Geraet noch nicht geprueft.

### Breitbild (optional), gebaut 26.12.2026 18:46 Uhr
Modul mit `hook/display/breitbild.c` (Export ScreenRegister, sonst gleiche Schnittstellen). Ab Werk aus. Einzelheiten: `Displayaufloesung.md`. Geprueft: 13 Faelle Modul am Rechner, Schalter an/aus/falsche Angaben/altes Modul/Rueckweg, custom.sh. Vorheriges Modul: `arbeit/release/hook_vor_breitbild/`.

### Auswahlmenue (gebaut 26.12.2026, ca. 19:20 Uhr)
- Geraet: `hmi-zusatz/menue/auswahl.sh` erzeugt `/mnt/persist/carplay/menue.esd`; Verknuepfung `engdefs/z_wcp.esd` (wie M.I.B. seinen Launcher einbindet). GEM liest die Seiten bei jedem Oeffnen neu. Schalter: `aus_pfeile|zeiger|tasten|cover`, `karte_aus`, `breitbild` in persist. Audis Codierspeicher (bitcheck) wird bewusst nicht benutzt.
- `jars.lst` hat eine dritte Spalte (Teil). Grundteil immer: carplay_hooks, wcp_tasten (enthaelt das Lebenszeichen fuer den Startschutz), wcp_frist, wcp_bus. Ohne Abbiegehinweise wird NavActiveIgnore.jar wieder geladen.
- `wcp_bus.jar`: gemeinsame Klassen aus coverart_hook.jar, zuletzt im Klassenpfad. Tasten starten die Verbindung zum Modul selbst.
- Jede Aenderung stellt den Startschutz auf streng (ein Fehlstart genuegt).
- Karte: Seite `carplay_drahtlos_karte` in `esd/Launcher-*.esd` (`esd/einfuegen.py`), Skripte `esd/scripts/wcp_*.sh` rufen custom.sh mit `WCP_NUR=<Markierung>` auf.
- Geprueft am Rechner: Seiten mit dem GEM-Leser aus der Geraetesicherung (0 Fehler), alle Kombinationen An/Aus, Start mit abgewaehlten Teilen, Schreibfehler, Rueckweg.
- Hauptschalter WIRELESS CARPLAY auf der Geraeteseite (`um carplay`: si_dauer, setzt si_versuche auf 0) und Text zu MMI, Firmware und eigenem Geraetestand (CachedTrain.txt). M.I.B.-Seite: `WCP_NUR=CARPLAY_EINBAU|CARPLAY_ENTFERNEN`, naechster Schritt aus `mod/wcp/grund.sh` (Pruefsummen, Firmware muss K3346 sein). Geprueft mit nachgebildeten Zustaenden und Platzhaltern fuer die Stufen; die Kette selbst ist am Geraet nur einzeln, nie ueber diesen Eintrag gelaufen.
- Status und Fehlerspeicher (26.12.2026, ca. 19:30 Uhr): `menue/status.sh`, `menue/bericht.sh`, `menue/protokoll.sh` (= mod/wcp/stufe4.sh, von listen.py kopiert), `hooks/wcp_merken.sh` (Funktion merk, eigene Variablen MK_*, weil wireless_boot.sh `_k` usw. selbst benutzt). Eintraege aus hmi_jars, hmi_waechter, karte, wireless_boot, auswahl. wireless_boot zaehlt alle 2 Minuten neue [ERR]-Zeilen des Moduls (nur Anzahl und Bereich).
- Achtung: `lsd.sh.*` enthaelt als Audi-Platzhalter eine FIN und IMSI (keine echten Daten). Diese Dateien nie bereinigen, die Pruefsummen muessen stimmen.

### Breitbild am Geraet und runder Zeiger (26.12.2026, ab 19:39 Uhr)
- Einbau ueber die M.I.B.-Seite vollstaendig, Auswahlseite benutzt. Mirko (mit Fotos): Breitbild geht, fuenf statt vier App-Spalten, Proportionen richtig, deutlich schaerfer. Gewaehlte Groesse: 1280x480. Die Annahme "keine hoehere Schaerfe" ist damit im Eindruck widerlegt, Ursache offen.
- Zeiger war ein liegendes Ei: `cursor_render` zeichnet fuer 1024x480, der Bildschirm zieht um 1,25 in die Breite (auch ohne Breitbild). Neu: `arbeit/zeiger/` (Quelle top11r, GPL-3.0, geaendert: `cursor_overlay_set_picture`), Faktor aus der Umgebung `CP_BREITBILD`, die `hmi_waechter.sh` aus `/mnt/persist/carplay/breitbild` setzt. Ohne Breitbild unveraendert. Mitte und Hoehe bleiben. Vorherige Fassung: `arbeit/release/zeiger_vor_rund/`.
- Bauen: Bauanfrage, die mit `zeiger` beginnt, baut nur dieses Programm.
- Geprueft: Lukas Zeichentest, Rundheit fuer alle Groessen und unbrauchbare Angaben, gleiche Bibliotheken und Bauart wie zuvor, Einbau/Aktualisieren/Rueckweg, Start mit und ohne Breitbild. Nicht am Geraet.
- STATUS meldete direkt nach dem Einbau drei Zeichenprogramme als Fehler (sie werden beim Einbau beendet). Jetzt Merker `/tmp/wcp_neustart` bis zum Neustart.
- Rueckmeldung Mirko 19:55 Uhr: Selbststart jetzt zuverlaessig, Zoom mit der Walze zuverlaessig, Breitbild funktioniert. Ohne Protokoll, nur nach Augenschein. Noch offen: runder Zeiger, die Groessen 1536 und 1920, langes Stehen, Kabel, zweites iPhone.
- Rueckmeldung Mirko 27.12.2026: Drehrichtung beim Kartenzoom war falsch herum. `zoom_umkehren=1` ist jetzt Vorgabe in tasten.conf (gilt nach Neustart, wirkt auf BAP-Auftrag und Walze).

### PDC neben CarPlay und Klimadaten mitlesen (30.12.2026)
- `pdc_hook.jar` unveraendert von top11r, neuer Teil `pdc` (Schalter `aus_pdc`). Geprueft: 0 offene Verweise gegen MU1438, keine Klasse doppelt mit unseren Jars, mitgelieferte Tests bestanden (auch die Gegenprobe). `CarPlaySession` fragt nur nach dem aktiven CarPlay-Geraet, drahtlos oder Kabel ist egal. Protokoll `/tmp/pdc_hook.log`.
- `wcp_klima.jar` (eigen, `arbeit/java/hmi_zusatz/klima/`), Teil `klima` (`aus_klima`): meldet sich als Zuhoerer bei DSICarAirCondition an, Start erst nach dem Lebenszeichen der Oberflaeche aus `Tasten.klima()`. Jede Aenderung einmal nach `/tmp/wcp_klima.log`, hoechstens 400 Zeilen. Der Bau bricht ab, wenn eine Klasse einen setAircon-/showAircon-Aufruf enthielte. Attribute 92/93 (ViewOptions) sagen, was das Auto kann.
- Geprueft am Rechner: KlimaTest, TastenTest, Einbau, Aktualisieren, Rueckweg, alle Auswahlen, Startschutz, Status. Nicht am Geraet. Offen: Aussehen der Einparkanzeige zusammen mit Breitbild 1280x480, ob das Klimageraet ueberhaupt Daten liefert.
- Vorherige Fassung: `arbeit/release/vor_pdc_klima/`.
- Einbauprotokoll der Karte (nach dem 27.12.): eingestellt war `Breitbild: 1920x720 292x110`, nicht 1280x480. Einbau von Zeiger und Drehrichtung vollstaendig. Rueckmeldung zum runden Zeiger steht aus.

### Navi-Pfeile korrigiert (30.12.2026)
- Rueckmeldung Mirko 08:11 Uhr: Breitbild 1920x720 laeuft fluessig. Pfeile im VC und HUD unzuverlaessig: falscher Stand, verzoegert oder gar nicht. Kein Protokoll einer betroffenen Fahrt; Ursachen aus dem Code (rgd_hook.jar von top11r gegen Lukas aktuelle Fassung) und an nachgestellten Fahrten belegt.
- 1: Der Abbiegepfeil kam erst ab 1500 m (Autobahn 3000 m), vorher immer "geradeaus". Bei Luka ist inzwischen "naechste Abbiegung immer zeigen" Vorgabe.
- 2: Stand "geradeaus" oder ein Eintrag ohne Angaben vorn in der Liste, wurde der Pfeil der uebernaechsten Stelle mit der Entfernung der naechsten gezeigt. Jetzt gilt nur der erste Eintrag (`Pfeil.naechster`).
- 3: Nach dem Abbiegen blieb der alte Pfeil bis zu 8 s stehen, wenn danach "Strasse folgen" kam (`keepTurnSteady`). Entfernt.
- 4: Neue Stelle ohne sofortige Entfernung: kurz "geradeaus". Durch 1 mit behoben.
- 5: karte.sh loescht `altscreen_intro`, wenn der Zeichner endet; die Datei sperrt sonst die Pfeile (nur im Code gesehen, nicht am Geraet).
- Umsetzung: `BAPBridge` aus rgd_hook.jar per KartePatch in wcp_karte.jar. Test `karte/test/PfeilTest.java`: alte Fassung 5 Faelle falsch, neue alle richtig. Protokoll zeigt die Pfeile jetzt ueber die ganze Fahrt.
- Bekannt, nicht geaendert: Nach einer Neuberechnung ohne neue Daten haelt Lukas Modul den letzten Pfeil ohne Zeitgrenze. Stillstand laenger als 30 s kurz vor dem Ziel beendet die Pfeile.
- Vorherige Fassung: `arbeit/release/vor_pfeile/`.

### Gleiche Ansicht im VC und Ruecksprung zum Audi-Navi (30.12.2026)
- Meldung Mirko 09:11 Uhr: MMI und VC zeigen immer gegensaetzliche Ansichten; das VC springt ab und zu zum Audi-Navi.
- Ansicht: Lukas Hook kennt "synchronized" (ohne `showsInstruments`), bei uns fehlte der Schalter. Neu: Menue, `/mnt/persist/carplay/karte_gleich`, `carplay.env` -> `CP_KARTE_GLEICH`, `alt_map_view_get()`. Vorgabe bleibt ergaenzend.
- Ruecksprung, Ursache 1: altscreen_render (top11r) loescht `altscreen_live`, wenn 15 s kein Bild kommt ("no picture in ... cluster given back"). Dass iOS bei stehender Karte nichts schickt, ist eine Annahme. Im Programm belegt, in keinem Protokoll gesehen. Private Aenderung einer Konstante: 294912 ms (`arbeit/karte_zeichner/patch.py`, nicht im Repo, nicht weitergeben). Bei Verbindungsende gilt weiter sofort "sender gone".
- Ursache 2: `ScreenModule.stockGuiding()` hielt ein offenes Pfeilfeld ohne CarPlay-Hinweise nach 5 s fuer Audi-Zielfuehrung. Jetzt nur mit vorhandener Audi-Route (`Kombikarte.audiRoute`). Test `karte/test/AnsichtTest.java`: alt true, neu false.
- Protokoll nennt beim Wechsel, ob der Bildstrom noch da war und ob das Audi-Navi eine Route hat.
- Nicht behoben: echte Unterbrechung des Bildstroms (Funk, neue Sitzung). Nicht am Geraet geprueft.
- Vorherige Fassung: `arbeit/release/vor_ansicht/`.

### Abbiegepfeil erst ab 1000 m (30.12.2026)
- Rueckmeldung Mirko 09:56 Uhr mit Paket 30.12.2026: Der Abbiegepfeil kommt viele km vorher. Gewuenscht: 1000 m. Das war Punkt 1 der Pfeilkorrektur ("immer zeigen"); er ist zurueckgenommen, die Punkte 2, 3 und 5 bleiben.
- `Pfeil.nah`: bis 1000 m, bei Autobahnstellen 2000 m, mit 100 m Spiel gegen Flackern. Fehlt die Entfernung noch, genuegt ein Abschnitt bis 1000 m, sonst geradeaus. Autobahn richtet sich nur noch nach der Art der Stelle, nicht mehr nach Abschnitten ueber 2 km Laenge. Ziele werden immer gezeigt.
- PfeilTest erweitert, alles bestanden. Vorherige Fassung: `arbeit/release/vor_pfeil1000/`.

### Abbiegepfeil nach Geschwindigkeit (30.12.2026, Paket 3)
- Wunsch Mirko 10:04 Uhr. Bis 60 km/h ab 500 m, bis 100 km/h ab 1000 m, darueber ab 2000 m. Ausfahrten und Autobahnwechsel mindestens 1000 m (Stau). Ein erschienener Pfeil bleibt stehen, auch wenn das Auto langsamer wird. Ziel immer.
- Quelle: `Tempo` meldet sich bei DSICarVehicleStates (Instanz 0) fuer Attribut 14 an, nur Zuhoeren, Start mit der ersten Zielfuehrung. Derselbe Weg lief am 27.12. in Stufe B2 der Diagnose im Auto; dort Geschwindigkeit gueltig mit 0 im Stand, Einheit 0. Werte in Fahrt sind noch nicht gemessen.
- Rueckfall: Ohne Wert ueber 5 km/h oder ohne Meldung seit 60 s gilt 1000 m, Autobahnstellen 2000 m (Paket 2).
- Protokoll (Kombikarte): Fahrzeugdienst gefunden, erste Fahrwerte, und zu jedem Pfeil Entfernung und Tempo.
- `karte/test/TempoTest.java`, PfeilTest und AnsichtTest bestanden. Nicht am Geraet.

### VC-Karte springt am Anfang und im Stand (30.12.2026, Paket 4)
- Rueckmeldung Mirko 14:09/14:10 Uhr mit Paket 1: gleiche Ansicht funktioniert. VC wechselt weiter ab und zu im Stand, am Anfang immer zwei- bis dreimal, dabei erscheint jedes Mal "CarPlay Navigation".
- KORREKTUR: "Ursache 1" oben (15 s ohne Bild) war falsch. Die Grenze gilt nur, solange nach dem Verbinden noch kein Bild gezeigt wurde. Die Programmaenderung ist zurueckgenommen, `altscreen_render` ist wieder das Original von top11r.
- Ursache: Das Begruessungsbild kommt bei jeder neuen Verbindung Modul -> Zeichenprogramm; dieses beendet sich nach jeder Verbindung. `altscreen_av.c` trennte bei neuer Codec-Beschreibung, Stau, ungueltigem Bild und neuem Strom (fuer Lukas Renderer unschaedlich). Passt zu lauf2/lauf3: erste Verbindung endet nach 39 bzw. 16 Bildern. Welcher der Faelle im Auto auftritt, ist nicht mitgeschnitten.
- Aenderung (nur K3346): Verbindung bleibt bestehen, SPS/PPS gehen mit dem naechsten Schluesselbild. Sendegrenze 3 s statt 1 s, weil der Decoder bis 1,7 s zum Oeffnen braucht.
- Beendet das iPhone den Strom selbst, startet das Zeichenprogramm weiterhin neu. Protokoll: Zeilen `alt-link` nennen jede Trennung mit Grund.
- `tests_karte/linktest.c`: alt 5 von 6 Faellen mit unnoetiger Trennung, neu keiner. avtest unveraendert bestanden. Nicht am Geraet.
