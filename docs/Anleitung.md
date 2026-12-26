# Anleitung: Wireless CarPlay im Audi MMI (MHI2, K3346)

Stand 26.12.2026. Gilt nur für das MMI mit Firmware **MHI2_ER_AUG22_K3346** (MU1438), für das dieses Projekt gebaut wurde.
Was am Auto schon bestätigt ist und was nicht, steht in Abschnitt 8.

## 1. Das Wichtigste vorab

- Jeder Schritt läuft über die M.I.B.-SD-Karte. Eine Konsole ist nicht nötig.
- Welcher Schritt läuft, bestimmt eine **leere Markierungsdatei** im Ordner `mod/wcp/` auf der Karte. Immer nur eine setzen, außer es steht hier anders.
- Während ein Skript läuft: **nicht „Zurück“ drücken, Karte nicht ziehen, Zündung nicht ausschalten.**
- Den Hinweis „Fahrbereitschaft herstellen“ vor dem Start des Skripts wegdrücken.
- Jede Datei wird vor und nach dem Austausch geprüft. Passt etwas nicht, bricht das Skript ab.
- Einrichten und Testen nur im Stand.

## 2. Voraussetzungen

- M.I.B. ist auf dem MMI eingerichtet, die SD-Karte enthält M.I.B. und den Ordner `mod` dieses Projekts.
- Der WLAN-Hotspot des MMI ist **eingeschaltet**. Ohne ihn gibt es kein drahtloses CarPlay.
- Das iPhone ist per Bluetooth mit dem MMI gekoppelt, Bluetooth, WLAN und Siri sind am iPhone an.
- Das iPhone ist nicht gleichzeitig mit einem anderen drahtlosen CarPlay-Gerät verbunden (zum Beispiel einem Nachrüst-Display).

Dieses Repo enthält nur Skripte und eigenen Quellcode. Die Audi-Dateien, die gebauten Programme und die Teile von top11r fehlen
absichtlich; ohne sie brechen die Skripte ab. Die `*.lst`-Dateien nennen Größe und Prüfsumme jeder fehlenden Datei.

## 3. Ein Skript starten

1. SD-Karte ins MMI stecken, Zündung an, warten, bis das MMI vollständig hochgefahren ist.
2. Green Menu (GEM) öffnen → M.I.B. → Advanced Settings → **Run Custom Script**
   (ältere M.I.B.-Fassungen: „Run individual script“).
3. Warten, bis „Fertig“ oder „!! Abgebrochen“ erscheint. Das Protokoll liegt danach in `mod/wcp/…_letzter_lauf.log`.
4. Nach einem Einbau oder Rückweg das MMI neu starten.

Eine Markierung setzen: am Rechner in `mod/wcp/` eine leere Datei mit genau dem Namen aus Abschnitt 6 anlegen, ohne Endung wie `.txt`.
Einbau-Markierungen heißen nach einem erfolgreichen Lauf `….erledigt`; Rückweg- und Status-Markierungen bleiben liegen und müssen
danach von Hand entfernt werden.

## 4. Einbau

### Von Grund auf

Reihenfolge der Markierungen, jeweils mit Neustart des MMI danach:

| Schritt | Markierung | Wirkung |
| --- | --- | --- |
| 1 | `STUFE_1B_EINBAU` | Bluetooth-Programm kann CarPlay ankündigen |
| 2 | `STUFE_3A_EINBAU` | Starter für den Smartphone-Dienst; Verhalten bleibt noch wie ab Werk |
| 3 | `STUFE_3B_EINBAU` | Startkette, Dienst und CarPlay-Modul |
| 4 | `STUFE_4_EINBAU` | CarPlay startet bei jedem Hochfahren ohne SD-Karte |
| 5 | `STUFE_5_EINBAU` | Zusätze: Navi und Karte im Virtual Cockpit, HUD, Zeiger, Tasten, Album-Cover, längere Wartezeit |

### Aktualisieren

Ist Stufe 4 schon eingebaut, genügt `STUFE_5_EINBAU`. Der Lauf tauscht zuerst geänderte Dateien der Startkette aus und baut dann
die Zusätze ein.

### Nach dem Einbau von Stufe 5

1. MMI neu starten.
2. **Bleibt der Bildschirm schwarz: MMI noch einmal neu starten.** Dann startet von selbst die originale Audi-Oberfläche.
3. CarPlay-Frage einmal bestätigen.

## 5. Benutzung

- **Verbinden:** Zündung an, iPhone in der Nähe. Beim ersten Mal fragt das MMI, ob CarPlay benutzt werden soll. Danach soll CarPlay
  von selbst starten. Direkt nach dem Hochfahren kann das über eine halbe Minute dauern.
- **Startet es nicht von selbst:** das iPhone im MMI in der Geräteverwaltung (Smartphone-Verbindung) antippen.
- **Ton:** CarPlay ist eine eigene Quelle. Musik, Navi-Ansagen und Siri laufen getrennt, wie per Kabel.

Mit Stufe 5 kommen dazu:

| Funktion | Bedienung |
| --- | --- |
| Karte im Virtual Cockpit | Navi-Ansicht wählen. Apple Karten oder Google Maps, je nachdem, was auf dem iPhone aktiv ist |
| Karte zoomen | linkes Lenkradrädchen drehen. Falsche Richtung: `zoom_umkehren=1` in `tasten.conf` (siehe unten) |
| Zurück zur Audi-Karte | `STUFE_5_KARTE_AUS`; am Lenkrad geht das absichtlich nicht mehr |
| Abbiegehinweise | Zielführung auf dem iPhone starten; Pfeil und Entfernung im Virtual Cockpit und im HUD. Mit Apple Karten und Google Maps |
| Zeiger | mit dem Finger über die Touch-Fläche des Drehreglers; geklickt wird mit **Druck auf den Drehregler**, nicht durch Antippen |
| Zoomen und Schieben in CarPlay | zwei Finger auf der Touch-Fläche |
| Tasten 1–8 | öffnen die hinterlegte App, solange CarPlay auf dem Bildschirm ist. Sonst behalten sie ihre Audi-Funktion |
| Album-Cover | erscheint bei der Wiedergabe im Virtual Cockpit |

### Teile einzeln an- und abwählen

Nach dem Einbau gibt es im grünen Menü die Seite **`carplay_drahtlos`** (ohne SD-Karte nutzbar). `[X]` heißt angewählt.

| Teil | Hinweis |
| --- | --- |
| **WIRELESS CARPLAY (Hauptschalter)** | aus: nach dem Neustart läuft der Original-Dienst von Audi, alle Dateien und die Auswahl der Zusätze bleiben |
| Abbiegehinweise im VC und HUD | |
| CarPlay-Karte im VC, Zoom | braucht die Abbiegehinweise; sie werden mit an- und abgewählt |
| Zeiger und Gesten über die Touch-Fläche | |
| CarPlay-Apps auf den Tasten 1–8 | |
| Album-Cover im VC | |
| Breitbild | Bildgröße für einen Nachrüstbildschirm mit 1920×720, ab Werk aus |

Eintrag auswählen, Meldung „GESPEICHERT“ abwarten, zurück, am Ende das MMI neu starten. Die Haken auf der Seite stimmen erst, wenn das
grüne Menü neu geöffnet wurde; die Meldung zeigt den Stand sofort. Startschutz und längere Wartezeit
gehören zum Grundteil und lassen sich hier nicht abwählen. Oben auf der Seite stehen das passende MMI (Audi MHI2), die passende Firmware
(MHI2_ER_AUG22_K3346, MU1438) und die Firmware des eigenen Geräts mit „passt“ oder „PASST NICHT“.

**Breitbild:** Das iPhone liefert ein breiteres Bild, das MMI verkleinert es auf seine 1024×480 Bildpunkte, der Bildschirm zieht es wieder
auseinander. Dadurch stimmen die Proportionen, eine App-Spalte mehr passt hinein, und das Bild wirkt am Auto sichtbar schärfer. Der Zeiger
wird passend schmaler gezeichnet und erscheint rund. Empfohlen ist 1280 × 480, so ist es am Auto bestätigt;
1536 und 1920 sind dort nicht getestet.

Einbauen, entfernen und Protokolle holen geht auch über M.I.B. → `carplay_drahtlos_karte`, ohne Markierungsdateien. „WIRELESS CARPLAY
einbauen“ erkennt den nächsten der vier Schritte selbst: nach jedem Schritt das MMI neu starten und den Eintrag wieder wählen, bis
„VOLLSTAENDIG“ erscheint. Bei anderer oder nicht lesbarer Firmware wird nichts geändert. „Komplett entfernen“ geht genauso rückwärts. Die Seite steht auf der
SD-Karte; am Rechner fügt `installer/esd/einfuegen.py <esd-Ordner der Karte>` sie ein.

### Status und Protokoll

Unten auf der Seite `carplay_drahtlos` (und auf `carplay_drahtlos_karte`):

- **STATUS anzeigen:** zeigt, ob Dienst, Hotspot, Netzregeln und die angewählten Zusätze laufen. `OK` in Ordnung, `--` Hinweis,
  `!!` Auffälligkeit. Nach dem Hochfahren zwei Minuten warten.
- **Fehlerspeicher:** Fehlstarts, abgestürzte Teile und Fehler beim Laden der Netzregeln werden mit Uhrzeit gemerkt und überstehen einen
  Neustart (`/mnt/persist/carplay/fehler.log`, höchstens 150 Zeilen, nur feste Texte ohne persönliche Daten).
- **PROTOKOLL erstellen:** direkt nach dem Problem und **vor einem Neustart**, SD-Karte oder USB-Stick eingesteckt. Die Datei liegt danach in
  `CarPlay_Protokolle/protokoll_<Nr>.txt`. Ohne Datenträger bleibt sie auf dem MMI und wird beim nächsten Mal mitkopiert.
  Zugangsdaten, Adressen, Namen, Straßen und Titel werden entfernt; vor dem Weitergeben trotzdem kurz durchsehen.

### Tasten 1–8 belegen

Belegung in `mod/wcp/stufe5/tasten.conf` ändern, `STUFE_5_TASTEN` setzen, Skript starten. Sie gilt ab dem nächsten Tastendruck.

```
1=com.apple.Maps
2=com.apple.Music
3=com.apple.mobilephone
4=com.apple.MobileSMS
5=net.whatsapp.WhatsApp
6=com.spotify.client
7=com.google.Maps
8=com.apple.podcasts
ueberall=0
```

Eine Taste ohne Eintrag behält ihre Audi-Funktion. Mit `ueberall=1` wechseln belegte Tasten auch aus der Audi-Oberfläche zu CarPlay.

## 6. Alle Markierungen für den Alltag

| Markierung | Wirkung |
| --- | --- |
| `STUFE_4_STATUS` | liest nur: Zustand und Protokolle sammeln. **Vorher nicht neu starten**, sonst sind die Protokolle weg |
| `STUFE_4_AUS` | Wireless CarPlay ausschalten, Dateien bleiben. Wieder ein: `STUFE_4_EINBAU` |
| `STUFE_5_EINBAU` | Zusätze einbauen oder aktualisieren |
| `STUFE_5_TASTEN` | Tastenbelegung übernehmen |
| `STUFE_5_KARTE_AUS` / `STUFE_5_KARTE_AN` | nur die CarPlay-Karte im Virtual Cockpit ab- oder einschalten |
| `STUFE_5_BREITBILD_AN` / `STUFE_5_BREITBILD_AUS` | Breitbild ein- oder ausschalten, Größe in `mod/wcp/stufe5/breitbild.conf` |
| `STUFE_5_RUECKWEG` | alle Zusätze der Oberfläche entfernen |
| `STUFE_3A_RUECKWEG`, `STUFE_3B_RUECKWEG`, `STUFE_1B_RUECKWEG` | siehe Abschnitt 7 |
| keine Markierung | allgemeine Zustandsprüfung, ändert nichts |

Liegen mehrere Markierungen auf der Karte, läuft pro Skriptstart nur eine. Vorrang haben `STUFE_5_RUECKWEG`, `STUFE_3B_RUECKWEG`,
`STUFE_4_AUS`, `STUFE_4_EINBAU`, `STUFE_5_EINBAU` (in dieser Reihenfolge); `STUFE_4_STATUS` kommt danach.

## 7. Ausbauen

Vollständig zurück auf den Werksstand, **in dieser Reihenfolge**, immer nur eine Markierung auf der Karte und nach jedem Schritt das
MMI neu starten:

1. `STUFE_5_RUECKWEG`
2. `STUFE_3A_RUECKWEG`
3. `STUFE_3B_RUECKWEG`
4. `STUFE_1B_RUECKWEG`

Die einzelnen Rückwege sind im Prüfstand am Rechner getestet, der vollständige Ausbau am Auto noch nicht.

## 8. Was ist bestätigt?

| Funktion | Stand |
| --- | --- |
| Bild, Musik, Navi-Ansagen, Siri, Quellenwechsel | am Auto bestätigt |
| Start ohne SD-Karte | am Auto bestätigt: mit der Korrektur aus Stufe 5 zuverlässig (26.12.2026) |
| CarPlay-Karte im Virtual Cockpit (große und kleine Ansicht), Album-Cover, Tasten 1–8 | am Auto bestätigt (26.12.2026) |
| Abbiegehinweise im MMI, Virtual Cockpit und HUD | am Auto bestätigt (26.12.2026) |
| Zeiger über die Touch-Fläche | am Auto bestätigt (26.12.2026) |
| Zwei-Finger-Gesten auf der Touch-Fläche | am Auto bestätigt |
| Zoom mit dem Lenkradrädchen | am Auto bestätigt, mit der Korrektur zuverlässig (26.12.2026) |
| Start von selbst ohne Nachfrage | am Auto bestätigt |
| CarPlay per Kabel nach dem Einbau, zweites iPhone, Verhalten nach Standby | nicht getestet |
| Auswahlseite im grünen Menü, Seite im M.I.B.-Menü | am Auto benutzt (Einbau, Breitbild); Abwählen einzelner Teile und Entfernen nur am Rechner geprüft |
| Breitbild für 1920×720, Bildgröße 1280 × 480 | am Auto bestätigt (26.12.2026): richtige Proportionen, eine App-Spalte mehr, sichtbar schärfer |
| Runder Zeiger bei Breitbild | gebaut, am Rechner geprüft, noch nicht am Auto |

## 9. Wenn etwas nicht geht

| Problem | Was tun |
| --- | --- |
| Schwarzer Bildschirm nach Stufe 5 | MMI noch einmal neu starten. Lief die Oberfläche mit den Zusätzen schon einmal, greift der Schutz erst nach drei misslungenen Starts in Folge |
| CarPlay erscheint nicht | Hotspot im MMI an? iPhone mit einem anderen CarPlay-Gerät verbunden? Sonst iPhone in der Geräteverwaltung antippen |
| Ton nur über Bluetooth | CarPlay ist nicht zustande gekommen: iPhone in der Geräteverwaltung antippen |
| MMI fragt jedes Mal neu | mit Stufe 5 behoben; vorher jedes Mal bestätigen |
| iPhone öffnet eine Anmeldeseite für das WLAN | Seite schließen, das WLAN aber nicht trennen |
| Karte im Virtual Cockpit ruckelt oder stört CarPlay | `STUFE_5_KARTE_AUS` |
| Skript meldet „Abgebrochen“ | nichts wiederholen, Meldung fotografieren, Protokoll auf der Karte ansehen |

Zur Fehlersuche: Problem herbeiführen, **ohne Neustart** `STUFE_4_STATUS` laufen lassen und
`mod/wcp/stufe4_status_letzter_lauf.log` auswerten. Der Filter blendet Adressen, Netznamen, Straßen und Titel aus; vor dem
Weitergeben trotzdem durchsehen.
