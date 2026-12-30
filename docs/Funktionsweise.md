# Funktionsweise

Technischer Überblick, Stand 26.12.2026. Einzelheiten und Messungen: `Installer_und_Testprotokoll.md`, `MMI_Erkenntnisse.md`.

## Ablauf einer Verbindung

1. **Hochfahren:** `si_startup` steht an der Stelle des Smartphone-Dienstes, zählt den Startversuch, startet `wireless_boot.sh`
   im Hintergrund und dann den angepassten Smartphone-Dienst mit `libsi_adapter.so`.
2. **Begleitskript** `wireless_boot.sh`: setzt nach 30 s stabilem Lauf den Zähler zurück, lädt die Netzregeln für AirPlay, hält den
   Dienst am Laufen und lässt bekannte iPhones suchen. Das MMI lädt seine Netzregeln beim Hochfahren mehrfach neu und löscht dabei
   die Ergänzung; deshalb prüft das Skript anfangs etwa alle 2 s.
3. **Bluetooth:** Das angepasste `btstack` kündigt CarPlay an. `wireless-daemon` weist sich über den vorhandenen
   Authentifizierungschip des MMI aus und übergibt dem iPhone die WLAN-Daten des Hotspots.
4. **WLAN:** `dio_manager` läuft mit `libcarplay_hook.so` und nimmt die AirPlay-Sitzung an (Bild, Ton, Bedienung).
5. **Oberfläche:** Der Adapter meldet das iPhone als CarPlay-Gerät. Die Audi-Oberfläche fragt einmal nach der Zustimmung und verbindet
   danach selbst.

## Stufe 5: Zusätze der Oberfläche

`lsd.sh` startet die Audi-Oberfläche. Die ergänzte Fassung fragt `hmi_jars.sh` nach Zusatz-Jars und stellt sie im Klassenpfad voran.

| Teil | Aufgabe | Herkunft |
| --- | --- | --- |
| `rgd_hook.jar`, `maneuver_render` | Abbiegehinweise in Virtual Cockpit und HUD | top11r |
| `altscreen_render`, `karte.sh` | CarPlay-Karte im Virtual Cockpit | top11r / eigen |
| `wcp_karte.jar` | Zoom mit dem Lenkradrädchen; beantwortet die Zoomaufträge des Virtual Cockpits (`java/hmi_zusatz/karte/`) | eigen |
| `touch_cursor.jar`, `cursor_render` | Zeiger und Zweifinger-Gesten | top11r; `cursor_render` für Breitbild angepasst |
| `coverart_hook.jar` | Album-Cover | top11r |
| `carplay_hooks.jar` | Verteiler für Tasten und Touch-Fläche, um die Stationstasten ergänzt | top11r / eigen |
| `wcp_tasten.jar` | Tasten 1–8 (`java/hmi_zusatz/`) | eigen, ändert `PresetManager` |
| `pdc_hook.jar` | Einparkanzeige neben CarPlay | top11r (nach Luka), unverändert |
| `wcp_klima.jar` | liest Klimadaten mit, `/tmp/wcp_klima.log` (`java/hmi_zusatz/klima/`); ohne Schaltbefehle | eigen |
| `wcp_frist.jar` | Wartezeiten und Zustimmung (`java/hmi_zusatz/frist.py`) | eigen, ändert Zahlenwerte in drei Audi-Klassen |
| `wcp_bus.jar` | gemeinsame Klassen für die Verbindung zum Modul, damit jeder Teil einzeln abwählbar ist | aus top11r |
| `menue/` | Seite `carplay_drahtlos`: Auswahl, Status, Protokoll | eigen |

### Auswahl

`menue/auswahl.sh` schreibt die Seite nach `/mnt/persist/carplay/menue.esd`; das grüne Menü liest sie bei jedem Öffnen. Die Auswahl steht als
kleine Dateien in `/mnt/persist/carplay/` (`aus_pfeile`, `aus_zeiger`, `aus_tasten`, `aus_cover`, `karte_aus`, `karte_gleich`, `breitbild`) und gilt ab dem
nächsten Start. `hmi_jars.sh` lädt nur die Jars der angewählten Teile.

### Ansicht der Karte im Virtual Cockpit

Das Modul meldet das VC dem iPhone als zweiten Bildschirm. Mit der Eigenschaft `showsInstruments` zeigt iOS dort die ergänzende Ansicht, ohne sie dieselbe wie auf dem Hauptbildschirm. `karte_gleich` lässt die Eigenschaft weg (`CP_KARTE_GLEICH` aus `carplay.env`).

Die Karte bleibt im VC, solange das Modul mit dem Zeichenprogramm verbunden ist. Das Modul hält diese Verbindung auch bei neuer Bildbeschreibung, Stau oder einem neuen Bildstrom. Endet sie, startet das Zeichenprogramm neu und zeigt wieder das Begrüßungsbild. Als Audi-Zielführung zählt nur eine wirklich vorhandene Route im Audi-Navi.

### Breitbild

Das Modul setzt vor der Anmeldung des Bildschirms die Bildgröße, die das iPhone liefern soll (`hook/display/breitbild.c`). Das Fenster bleibt
1024×480, der Videochip verkleinert das Bild darauf. Der Nachrüstbildschirm zieht es danach um den Faktor 1,25 in die Breite. `cursor_render`
zeichnet den Zeiger deshalb um denselben Faktor schmaler; die Bildgröße gibt ihm `hmi_waechter.sh` als `CP_BREITBILD` mit.

### Zoom im Virtual Cockpit

Das Virtual Cockpit schickt beim Drehen einen Auftrag (BAP MapScale) und erwartet eine Antwort. Bleibt sie aus, wiederholt es ihn fünfmal und
hält die Navigation dann für nicht verfügbar. Ab Werk antwortet die Oberfläche nur mit sichtbarer Audi-Karte; `wcp_karte.jar` antwortet selbst.

### CarPlay-Karte

iPhone → Bildstrom 111 (1440×540) → `libcarplay_hook.so` (Port 6031) → 127.0.0.1:17111 → `altscreen_render` → Virtual Cockpit.
Oberfläche und Zeichner verständigen sich über kleine Dateien in `/dev/shmem` (`altscreen_*`); eine Brücke im Modul übersetzt sie in
die Befehle für Ansicht und Zoom. Aktiv ist der Weg nur, wenn Stufe 5 eingebaut ist und `/mnt/persist/carplay/karte_aus` fehlt
(siehe `carplay.env`).

### Wartezeiten

Ab Werk wartet die Oberfläche 14 s auf „verbunden“ und 10 s auf „gestartet“ und versucht es danach nicht erneut. Meldet der
Smartphone-Dienst `FAILED_NO_CARPLAY_DEVICE`, löscht sie zusätzlich die gespeicherte Zustimmung. `wcp_frist.jar` setzt beide Zeiten auf
45 s und lässt die Zustimmung stehen. Die Werte gelten auch für Kabel und Android Auto.

## Schutz gegen Fehlstarts

- **Smartphone-Dienst:** Zähler `si_versuche`. Nach vier Starts ohne stabilen Lauf startet das Original.
- **Oberfläche:** Zähler `hmi_versuche`. Solange die Zusätze noch nie erfolgreich liefen, genügt ein Fehlstart, danach drei in Folge.
  Fehlt eine Datei, passt eine Größe nicht oder ist der Zähler unlesbar, startet die Oberfläche wie ab Werk.
- **Einbau:** Prüfsumme vor und nach jedem Austausch, Austausch durch Umbenennen, Sicherungen auf Gerät und Karte.

## Wichtige Orte auf dem Gerät

| Ort | Inhalt |
| --- | --- |
| `/mnt/app/root/hooks/` | Startkette, Dienst, CarPlay-Modul |
| `/mnt/app/root/si-wireless/` | angepasster Smartphone-Dienst und Original |
| `/mnt/app/root/hmi-zusatz/` | Zusätze der Oberfläche |
| `/mnt/persist/carplay/` | Freigaben, Zähler, Einstellungen, Kopplungen |
| `/tmp/carplay_*.log`, `/tmp/wcp_*.log` | Protokolle, nach einem Neustart weg |

## Entwickeln

1. Quellcode vorbereiten und bauen: siehe `README.md` und `BAUANLEITUNG_MHI2.md`.
2. Gebaute Dateien in `installer/paket/…` legen, `installer/listen.py` erneuert die Prüflisten.
3. Der Einbau von Stufe 5 verlangt genau das CarPlay-Modul aus der Prüfliste (`modul`); beide Listen müssen zusammenpassen.
4. `java/hmi_zusatz/bauen.sh <Arbeitsordner>` baut die Tasten, `frist.py <MU1438-base.jar> <Ziel.jar>` die Wartezeiten.
