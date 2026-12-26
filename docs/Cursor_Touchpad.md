# Konzept: Zeiger (Cursor) ueber die Touch-Flaeche des Dreh-Drueck-Stellers (MHI2 K3346)

Stand 26.12.2026, nur am Rechner erarbeitet (Agentenbericht, von mir nicht im Einzelnen nachgeprueft).
P = arbeit/port_mhi2, T = repos/mhi2-aug22-carplay ("top11r").

## Wichtigster Fund
top11r hat Lukas Zeiger bereits auf K3346 portiert (ab k3346-v1.7.0; Quelle `T/src/touch_cursor/`, Programme
`bin/touch_cursor.jar`, `carplay_hooks.jar`, `cursor_render`, `libtouch_pinch.so`) – fuer CarPlay per Kabel.
Nicht neu entwickeln, sondern uebernehmen. Nutzungsrecht wie beim VC-Konzept vor Weitergabe klaeren.

## Ablauf bei Luka (gelesen)
- Eingabe kommt nur aus Java: Patch an `VirtualButton` leitet `touchPadPressed/Moved/Released` an
  `input/CursorPad.handle`.
- Ans iPhone: ueber den Werks-Dienst (`postTouchEvent`), nicht ueber den Hook-Bus. Geklickt wird mit dem
  DRUCK AUF DEN DREHKNOPF; Antippen der Flaeche klickt absichtlich nicht. "Tippen = Antippen" waere eine Aenderung.
- Dem iPhone wird ein hochaufloesender Touchscreen gemeldet (Bit 4 in `inputFeatures`), kein Zeigergeraet.
- Den Zeiger zeichnet das MMI selbst (`hook/touch_cursor/cursor_overlay.c`); Zustand ueber Bus 19810.
- `cursor-pinch`: Zweifinger-Gesten (Zoomen, Schieben) ueber einen ersetzten HID-Deskriptor (1023x479).

## Meldung "native QNX Screen cursor unavailable" auf MHI2
Das Modul sucht `libscreen.so.1`; im MHI2-Abbild gibt es kein libscreen (vorhanden: `libdisplayinit.so`,
`libnvwinsys_kd.so`). top11r loest das mit dem eigenen Programm `cursor_render` (KD/EGL/GLES, Ebene 99).
Das Overlay ist noetig; bei gemeldetem Touchscreen zeichnet iOS keinen Zeiger (Einschaetzung).

## Werksverhalten
Die Werks-Oberflaeche meldet ein Touchpad (Bit 8) und schickt Ereignisse als Trackpad-Eingabe ans Telefon
(nur Fokusspruenge). `dio_manager` kennt Trackpad, Touchscreen und Knopf als HID-Geraete; die Auswahl kommt
von der Oberflaeche ueber `startService`.

## top11r im Detail
- Gleiche Bedienung wie bei Luka; einstellbar Cursor/D-Pad und Geschwindigkeit. Eigene Ports 19812/19813.
- `cursor_render` wird von einer Huelle um `mm-ipod` gestartet, also nur bei iPhone am Kabel -> drahtlos
  braucht es einen eigenen Start (Folgerung).
- `libtouch_pinch.so` und unser Hook-Modul `cursor-pinch` greifen an derselben Stelle ein: nur eines verwenden.
- `carplay_hooks.jar` ersetzt dieselbe Klasse wie Lukas Java-Teil: beides zusammen geht nicht.
- `install.sh` von top11r ist eine Dauerinstallation und raeumt fremde Testordner ab: nicht nebenbei ausfuehren.

## Abhaengigkeiten
- Java ist fuer diesen Weg zwingend; kein nativer Zugang zum Pad gefunden (nicht erschoepfend gesucht).
- Offene Kernfrage: Zeiger und Drehknopf haengen an einer aktiven CarPlay-Sitzung der Oberflaeche. Ob die im
  drahtlosen Betrieb ohne Kabelgeraet entsteht, ist unbelegt.
- Fenstergroesse: Die Pruefung auf 1024x480 liest die Java-Konfiguration; `dio_manager` muss trotzdem
  1024x480 nutzen. 1024/480 stehen fest in Pruefung, Deskriptor, Overlay und Buskommando -> bei spaeter
  breiterer Aufloesung mit anzupassen.

## Stufen
0. Ohne Einbau, im ersten 3b-Lauf: ueber die Flaeche wischen und Drehknopf bedienen; bewegt sich der
   CarPlay-Fokus? Im Systemprotokoll nach `<SCREEN> knob : … touchPad:` und `<TouchPad> X Resolution` suchen.
1. Fluechtig: `cursor_render` aus /tmp starten; erwartet in `/tmp/cursor_render.log`: `native cursor ready`.
   Sichtbar wird ohne Jar nichts.
2. Java dauerhaft: `carplay_hooks.jar`, `touch_cursor.jar` und eine minimale DisplayManager-Jar (nur Ebene 99).
   Vorher Verweispruefung am Rechner und ein Rueckweg ohne Oberflaeche. Zuerst per Kabel.
3. Zweifinger-Gesten.
4. Drahtlos: Renderer-Start selbst einhaengen, Sitzung der Oberflaeche nachweisen.

## Risiken
Fehlerhafte oder doppelte Jar kann den Start der Oberflaeche verhindern; die DisplayManager-Jar betrifft das
ganze Display.

## Empfehlung
Stufe 0 an den ersten 3b-Lauf anhaengen. Erst danach entscheiden, ob top11rs Zeiger eingebaut wird.
