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
