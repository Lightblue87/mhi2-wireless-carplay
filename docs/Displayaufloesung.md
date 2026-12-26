# CarPlay-Aufloesung (MHI2 K3346, Nachruest-Bildschirm 1920x720)

Stand 26.12.2026, 18:55 Uhr. Gebaut, am Rechner geprueft, am Geraet noch nicht. Abschaltbar.

## Ergebnis
- CarPlay laeuft heute mit 1024x480, der vollen Ausgabegroesse des MMI (Protokoll: "display width=1024 / height=480").
- Das MMI gibt immer 1024x480 aus. Mehr echte Bildpunkte kommen beim Nachruestbildschirm nicht an. Er zieht das Bild vermutlich auf 1920x720, dann ist alles um 1,25 zu breit (nicht mit Foto belegt).
- Loesung: Das iPhone soll ein Bild im Format 8:3 liefern (1280x480, 1536x576 oder 1920x720). Der Videochip staucht es auf 1024x480, der Bildschirm zieht es wieder auseinander. Gewinn: richtige Proportionen und mehr Platz in der Breite, KEINE hoehere Schaerfe. Ob iOS dafuer eine App-Spalte mehr zeigt, entscheidet iOS (offen).

## Belege im Original
- `dio_manager`: Bildgroesse +0x2c4/+0x2c8 und Fenster +0x2cc/+0x2d0 sind getrennt; `checkForScaling` (0x14a2d0) meldet selbst "scaling down from %dx%d to %dx%d" (720x360 wird als 960x480 angefordert).
- `libairplay.so`: `NvssVideoImpl::configure` (0x7febc) setzt Quellrechteck = Bildgroesse, Zielrechteck = Fenster + Versatz. Im Aufbau der `libnvss_video.so` keine Obergrenze gefunden, nur Pruefung auf 0.
- Beruehrungsgeraet (0x141590) nutzt das Feld im Manager, nicht den Bildschirm-Eintrag: bleibt 1024x480, der Zeiger muesste weiter passen.

## Umsetzung
- `hook/display/breitbild.c` im Zusatzmodul: vor `ScreenRegister` werden nur widthPixels, heightPixels, widthPhysical, heightPhysical ersetzt; bei jedem Fehler zurueck auf die alten Werte. Ohne `CP_BREITBILD` geschieht nichts.
- Schalter: `STUFE_5_BREITBILD_AN` / `_AUS`, Groesse in `mod/wcp/stufe5/breitbild.conf`, auf dem Geraet `/mnt/persist/carplay/breitbild`, gelesen von `carplay.env`. Wirksam nach Neustart. Stufe-5-Rueckweg entfernt ihn.
- Flaeche 292x110 mm = 12,3 Zoll im Format 8:3 (gerechnet).

## Risiken
- Falsches Bild betrifft nur CarPlay, die Audi-Oberflaeche bleibt. Ausschalten per Karte.
- 1920x720 und Kombi-Karte 1440x540 zusammen liegen nahe an der ueblichen Grenze des Videochips (1080p mit 30 Bildern, nicht gemessen). Deshalb zuerst 1280x480.

## Ganzes MMI neu skalieren: nicht gebaut
- Oberflaeche ist fuer 1024x480 gezeichnet; der Anzeige-Manager gibt im Vollbild auf den Ausgang `Tegra:TFTLCD0` aus (`displaymanager.json`). Eine Aufloesung steht dort nicht; sie kommt vermutlich aus Treiber/Startsystem. Aendern hiesse Bootbereich flashen: Gefahr eines dauerhaft schwarzen Bildschirms, und der Nachruestbildschirm muesste das neue Signal annehmen.
- Ungefaehrlich waere nur, das Bild am Nachruestbildschirm selbst umzustellen (falls er Seitenverhaeltnis oder MMI-Aufloesung im Menue anbietet).

---
# Aelteres Konzept (ueberholt, soweit oben anders)

# Konzept: CarPlay-Aufloesung (MHI2 K3346, Nachruest-Bildschirm 1920x720)

Stand 26.12.2026, nur am Rechner erarbeitet (Agentenbericht, von mir nicht im Einzelnen nachgeprueft).

## Kernergebnis
800x480 ist sehr wahrscheinlich NICHT die Werksvorgabe dieses Geraets, sondern die Voreinstellung von Lukas
Empfaengerbruecke. Die Bedienoberflaeche wuerde laut Code 1024x480 liefern. `dio_manager` kann freie Groessen.
(Der Vermerk "800x480 Werksvorgabe" weiter oben in LIESMICH.md waere damit falsch.)

## Herkunft (gelesen)
- `wireless/receiver_bridge/bridge.c`, `post_first_start` (~Z. 440-460): nur wenn Breite/Hoehe im Manager 0
  sind, nimmt die Bruecke sie aus der Tabelle in `dio_manager` nach `MHI2Q_BRIDGE_DISPLAY_MODE`
  (`build_offline.py:22`, Standard 0). Tabelle (Datei-Offset 0x914f4): 0 = 800x480, 1 = 960x540, 2 = 1024x480.
- `dio_manager` 0x14d1e8-0x14d258, 0x14d3cc: Modus aus der Startnachricht der Oberflaeche; Modus 3 = freie
  Breite/Hoehe. Ziel im Manager: +0x2c4/+0x2c8, Masse in mm +0x2d4/+0x2d8, Versatz +0x2dc/+0x2e0.
- Java (`MU1438-base.jar`): `ScreenRes` Standard 2 -> 1024x480, DSI-Modus 2; mm-Masse 188x88 (bzw. 152x91).
  `CarplayDSIController.startService` uebergibt bei Modus "CUSTOM" eigene Werte.
- `dio_manager.json`: nur `maxFPS:30`, keine Groesse.

## Ausgabe an den Nachruest-Bildschirm
- `displaymanager.json`: Terminal `Tegra:TFTLCD0`, Vollbild, keine Ausgabeaufloesung in der Datei.
- Vermutung, nicht belegt: Das MMI gibt 1024x480 aus und der Bildschirm skaliert auf 1920x720. Streckt er
  flaechenfuellend, ist alles um den Faktor 1,25 zu breit. Ein Foto (Kreis auf dem Schirm) klaert das.
- Folgerung daraus: Mehr als 1024x480 echte Bildpunkte kommen nicht an; zu gewinnen sind Aufteilung und
  richtige Proportion, nicht Schaerfe.

## Lukas Loesung
Kein Aufloesungsschalter fuer das Hauptdisplay; einzige Stellschraube ist `--display-mode 0/1/2` beim Bauen.
Eigene Pixel-/mm-Werte setzt er nur fuer das Kombiinstrument (1440x542).

## Grenzen
Keine maximale Breite/Hoehe oder H.264-Stufe im Code gefunden; `maxFPS` 30. Wie `dio_manager` Quell- und
Zielrechteck an den Dekoder gibt (Skalieren oder Abschneiden), ist nicht untersucht.

## Wege
A. Werksgroesse 1024x480 (kleiner Aufwand, kleines Risiko): Bruecke mit Modus 2 bauen, mm-Masse 188/88 setzen,
   falls 0. Fluechtig testbar ueber den Hook. Erfolg: Protokoll zeigt 1024/480, Bild fuellt die Flaeche.
B. Breiter melden, MMI skaliert (mittel): z. B. 1280x480 (8:3) mit proportionaler mm-Breite, Fensterziel bleibt
   1024x480. Vorher klaeren, ob Breite/Hoehe auch das Fensterrechteck bestimmen. Am besten als
   Umgebungsvariable der Bruecke, dann ohne Neubau probierbar. Erfolg: Kreise bleiben rund, evtl. eine
   App-Spalte mehr. Fehlschlag: abgeschnittenes/schwarzes Bild.
C. Ausgabe des MMI wirklich aendern (hoch, riskant): betrifft Treiber und ganze Oberflaeche. Nicht empfohlen.

## Empfehlung
Erst wenn die Grundfunktion laeuft: A fluechtig testen und ein Foto vom Schirm machen. Wenn die Streckung
belegt ist, B mit 1280x480.
