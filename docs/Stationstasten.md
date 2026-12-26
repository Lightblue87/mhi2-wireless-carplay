# Konzept: CarPlay-Apps auf den 8 Stationstasten (MHI2 K3346)

Stand 26.12.2026, nur am Rechner erarbeitet (Agentenbericht, von mir nicht im Einzelnen nachgeprueft).
"Gelesen" = im Quelltext/Dokument/Abbild gefunden; "Vermutung" ist markiert.

## Kurzfazit
Der App-Start braucht kein Cinemo und ist vermutlich schon ohne Java-Oberflaeche testbar. App-Liste und
Icons vom iPhone haengen bei Luka an Cinemo und kommen auf MHI2 so nicht an.

## Ablauf bei Luka (gelesen; Pfade unter arbeit/port_mhi2/java_patch/com/luka/carplay)
1. Taste -> Audis `de/eso/widgets/preset/PresetManager.handleExecution(int)` (gepatcht) -> Handler mit
   executionType 8, `applinks/CarPlayPresetHandler.java:99`.
2. `requestExecute` (:366) -> `AppLinksManager.launchApp` (:625).
3. `input/ConsoleKeyCarPlay.openUrl("app:<bundle>")` (:156) -> `DSICarplay.requestUI2(url)`; liegt CarPlay
   nicht vorn, wird die Adresse geparkt und umgeschaltet.
4. Im dio_manager wird daraus `AirPlayReceiverSessionRequestUI` (libairplay). Kein iAP2, kein HID, kein Cinemo.
Ueber den Bus 127.0.0.1:19810 (Java = Server) laufen nur App-Liste (0x0047), Icon (0x0048), Refresh (0x011F).

## Belegung und Speicherung (gelesen)
- App-Liste vom iPhone per iAP2 0xAD00/01, Icons 0xAD03/04 (`hook/applinks/applinks_hook.c`).
- Belegen: langer Druck auf eine markierte App oder im Menue `AppLinksSettingsMenu`.
- Abgelegt in Audis Preset-Speicher als `carplay:app:<bundle>|<Kategorie>`, executionType 8;
  Kataloge/Icons unter `/mnt/persist/carplay/applinks/`.
- Ohne aktives CarPlay: Fehler; nicht belegte Tasten behalten die Radiofunktion.

## Stand MHI2
- Entwurf `arbeit/java/port/`: `PresetPatchMHI2` findet alle Eingriffsstellen (Hashes MU1438), 454 Verweise,
  0 offen; nie am Geraet gelaufen. Lukas uebriger Java-Code ist nicht portiert.
- `DSICarplay` auf MU1438 hat nur `requestUI(int)`, kein `requestUI2`.
- `lsd.sh` haengt `lsd/jars/*` vor `lsd.jxe` in den Bootclasspath (gepatchte Klassen verdecken Originale).
- Nativ: MHI2-`libairplay.so` exportiert `AirPlayReceiverSessionRequestUI`, per LD_PRELOAD abfangbar.
  `hook/media/media_nav_hook.c` (~:306-420): Busbefehl 0x0121 mit Text (z. B. `app:com.spotify.client`)
  ersetzt die Adresse des naechsten RequestUI-Aufrufs innerhalb von 2 s. Der Code ist im gebauten Hook enthalten.
- Vermutung/unbelegt: dass iOS `app:`-Adressen in dieser Sitzung annimmt; App-Liste ueber
  `libiap2client` (`iap2_app_launch`, `iap2_raw_msg_send`) ist offen.

## Weg
Probe A (fluechtig, ohne Java): kleiner QNX-Helfer lauscht auf 127.0.0.1:19810, nimmt den Hook an und
sendet etwa 30 s lang 0x0121 mit einer App-Adresse; waehrenddessen in CarPlay auf Radio und zurueck wechseln.
Erfolg: Protokollzeile "requestUI override" und die App erscheint. Vorher klaeren, ob der Bus-Code den Server
ohne Antwort annimmt. Setzt voraus, dass CarPlay am MMI sichtbar laeuft (Stufe 3).

Probe B (dauerhaft): kleines Jar in `eso/hmi/lsd/jars/` mit Bus-Server, `PresetPatchMHI2`-Klassen, Start
ueber 0x0121 + `requestUI(int)`, feste App-Liste oder Konfigurationsdatei statt iPhone-Katalog.

## Risiken
- Ein fehlerhaftes Jar kann den Start der Oberflaeche verhindern; dann ist vermutlich auch das Green Menu
  nicht erreichbar. VOR dem Einbau braucht es einen Rueckweg ohne Oberflaeche (automatische Ruecknahme beim
  Hochfahren oder gepruefter Shell-Zugang).
- Gespeicherte Belegungen mit executionType 8 bleiben nach Entfernen des Jars zurueck (Verhalten ungeprueft).

## Naechste Bauschritte
1. Test-Helfer fuer 0x0121 bauen und am Rechner gegen den Bus-Code testen.
2. Probe A mit geladenem Hook.
3. Rueckweg fuer Jars ohne Oberflaeche festlegen.
4. Minimal-Jar mit einer fest belegten Taste, am Rechner linken (`tools/java_linkage.py`).
5. Belegung aller 8 Tasten per Konfigurationsdatei.
6. Spaeter: Menue, Icons, App-Liste.
