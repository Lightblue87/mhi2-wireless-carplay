# Konzept: CarPlay im Virtual Cockpit und Head-up-Display (MHI2 K3346)

Stand 26.12.2026, nur am Rechner erarbeitet (Agentenbericht, von mir nicht im Einzelnen nachgeprueft).
P = arbeit/port_mhi2, T = repos/mhi2-aug22-carplay ("top11r").

## Kernbefunde
1. Drahtlos braucht die Routenfuehrung kein Cinemo: Der Dienst meldet die Komponente an und reicht die
   Nachrichten an den Hook weiter (`wireless/daemon` `control.rs:459-489, 703`; `hook_framework.c:1363-1430`).
   Im Code vorhanden, am Geraet nie gelaufen.
2. Dieser Weg laeuft nur im Betrieb ueber den Smartphone-Dienst (Stufe 3b), nicht im Einzeltest 2d
   (`bridge.c:835-846` verlangt die `CP_SI_*`-Bindung). Deshalb waren die Module im Test nur "registriert".
3. top11r ist eine fertige VC-Loesung fuer genau K3346 (Karte, Abbiegehinweise, HUD-Pfeil laut README).
   Ihr Java-Bus passt nach Port (127.0.0.1:19810) und Kennung `CPHB` zu Lukas Hook. Ob die Nachrichtenfelder
   und das Renderer-Protokoll uebereinstimmen, ist offen.

## Lukas Funktionen und Wege (gelesen)
Hook-Module -> TCP-Bus 19810 -> Java (Server) -> BAP bzw. Renderer -> Kombi.
- Manoever, Entfernung, Strasse, Spuren: iAP2 0x5201/2/4, `hook/routeguidance/rgd_hook.c` -> `BAPBridge.java`
  -> `CombiBAPServiceNavi` (VC-Kachel, HUD) und Pfeilgrafik `maneuver_render` (Port 19800).
- Kartenbild: CarPlay-altScreen, Strom 111, `hook/altscreen/` -> `altscreen_render`, Kombi-Layer.
- Titel/Cover: 0x5001, `coverart`, `media_nav`. Telefon: 0x4155/58/71, `telephony`. Zieluebergabe: 0x10DB.
- Die Quelltexte der Renderer liegen nicht in den lokalen Klonen.

## Cinemo
- Kabelweg: Modulstart und Nachrichten haengen an Cinemo (`hook_framework.c:421-437, 1107-1313`) -> auf MHI2 tot.
  `dio_manager` nutzt aus `libiap2client` nur connect/disconnect/eap/gps; kein gleichwertiger Abgriff gefunden.
- Drahtlos: Ersatzweg ueber den Dienst, siehe Kernbefund 1.

## Werksstand MHI2
Kein Hinweis gefunden, dass die Werks-Software CarPlay-Abbiegehinweise ins Kombi gibt (Vermutung: nein).

## Unterschiede MHI2 <-> MHI2Q
- Lukas Jar laeuft auf MHI2 nicht (469 offene Verweise); `CombiBAPServiceNavi` und `DisplayManagerMIB2High`
  sind vorhanden.
- top11r greift iAP2 in `mm-ipod` ab (Kabelweg); drahtloses iAP2 laeuft dort nicht durch (Schlussfolgerung).
- top11r liefert `maneuver_render` und `altscreen_render` fuer MHI2 als Programme. Laut README "private build"
  auf Basis fremder Patches: Nutzungsrecht vor Weitergabe klaeren.

## Stufen
0. Daten nachweisen (ohne Java): beim ersten 3b-Lauf in Apple Karten eine Route starten. Erwartet in
   `/tmp/carplay_hook.log`: `Route Guidance module initialized`, `Sent 0x5200`, `Update: state=… road=…`,
   `Maneuver: idx=…`. Die Zeilen enthalten Strassen- und Zielnamen -> nicht weitergeben, im Protokoll maskieren.
1. Hinweise ins VC/HUD: `rgd_hook.jar` + `maneuver_render` von top11r, gespeist von Lukas Hook; vorher
   Busfelder und Renderer-Protokoll am Rechner vergleichen. Alternative: Lukas `BAPBridge` portieren.
2. Medien/Telefon im VC.
3. Kartenbild (Strom 111): `alt111=0` im Test heisst, der Strom wurde nicht aufgebaut; Ursache offen.
HUD kommt voraussichtlich mit Stufe 1 (BAP-Symbol), am eigenen Auto unbelegt.

## Risiken
Jars ersetzen Klassen der Oberflaeche und brauchen einen Neustart; nicht fluechtig. Rueckweg ohne Oberflaeche
vorher festlegen (siehe Stationstasten.md).

## Empfehlung
Keinen eigenen Umweg bauen: Stufe 0 beim ersten 3b-Lauf mitnehmen. Parallel am Rechner top11rs Busfelder und
Renderer-Protokoll mit Lukas Hook vergleichen.
