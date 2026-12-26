# Bauanleitung Wireless CarPlay für MHI2 (MU1438, MHI2_ER_AUG22_K3346)

> **Historischer Entwurf vom 25.12.2026.** Die Aussagen zu nicht gebauten oder nicht getesteten Teilen geben den damaligen Stand wieder. Für die aktuelle SD-Vorbereitung [PAKET_ERSTELLEN.md](PAKET_ERSTELLEN.md), für die Benutzung [SD_KARTE.md](SD_KARTE.md) lesen. Den aktuellen Gerätestand nennt die README.

Stand: 25.12.2026, kurz nach Mitternacht. Gehört zu `MMI_Erkenntnisse.md`.

## Kurzfassung
- Der Arbeitsbaum `arbeit/port_mhi2/` ist Lukas Projekt (Commit ac6817a) mit allen bisher hergeleiteten MHI2-Anpassungen.
- **Es ist noch nicht "nur bauen".** Fünf Bausteine sind baufertig (alle Werte nur statisch hergeleitet), für einen gibt es einen Entwurf, fünf sind noch zu entwerfen (Tabelle unten). Der größte offene Block ist die Empfänger-Brücke in dio_manager.
- Der SI-Adapter baut für MHI2 nur mit dem ausdrücklichen Schalter `-DSI_MHI2_STATIC_ONLY_ACK`. Er erinnert daran, dass alle Werte nur statisch hergeleitet sind.
- Nichts hiervon ist gebaut oder am Gerät gelaufen. Am MMI wurde nichts geändert.

## Voraussetzung: Lizenz
Gebaut wird erst, wenn eine eigene QNX-6.5-Lizenz oder eine belegte Erlaubnis von QNX vorliegt (Anforderungen: `MMI_Erkenntnisse.md`, Abschnitt 8). Die Nachricht vom 24.12. gilt nicht als Erlaubnis; das war so besprochen. `/Volumes/Lexar/qnx-dev/README.md` nennt sie noch als Grundlage und sollte entsprechend berichtigt werden.

## Status je Baustein
| Baustein | Dateien | Status | Offen |
| --- | --- | --- | --- |
| Bluetooth-Eingriff (btstack) | wireless/graft/graft.c, deploy/binpatch/btstack_patcher.py | **baufertig (Werte statisch)** | Belegt: remDev-Adresse +0x0d und Zustand +0x26 (0x1e20e8 ff.), SDP-Ergebnis +0x30/+0x34 (0x1d4b10). Nur wahrscheinlich: remDev +0x0c und die Strukturgrößen (gleiche SDK-Funktionen, 19 Signaturen byte-gleich). |
| smartphone_integrator: Prüfer und Patcher | deploy/binpatch/si_wireless_patcher.py | **baufertig (ohne USB-Re-Arm)** | Profil `mhi2-k3346` mit 17 eindeutigen Signaturen; `resolve_si` läuft durch. USB-Re-Arm wird nicht angewendet (Befehl nur Kandidat). |
| smartphone_integrator: Adapter | wireless/si/si_native.c, si_layout.h, si_runtime_guard.* | **baufertig (Werte statisch)** | Alle Abstände eingetragen und im Kopf von si_layout.h belegt. Nur abgeleitet: SI_L_INFO_TAIL_A/B. Berichtigt: `upsert` ist auf MHI2 addUniqueID(dp, Schlüssel, Name) bei 0x16bdbc (vorher falsch 0x17e178); Aufruf im Adapter angepasst. "Decoder not ready": Der Adapter prüft wie das Original und überlässt die Anfrage dem Original, solange der Decoder nicht bereit ist. Probelauf: Der Patcher erzeugt offline aus einer Kopie einen Kandidaten; Trampoline für cleanup und connect geprüft. |
| AirPlay-Hook | hook/wireless/media.c, wireless_hook.c, stock210_fingerprint.h, deploy/binpatch/wireless_install.py | **baufertig (Werte statisch)** | Sitzungsfelder eingetragen (480, 488, 556, 604, 5068, 694 und die −8/+8-Abstände). Fingerabdruck-Tabelle für MHI2 erzeugt; Lukas `check_airplay` meldet auf dieser libairplay.so "ready". HTTP-Nachrichtenfelder (CP210_MSG_*, CP210_CNX_*) nicht einzeln geprüft. |
| Empfänger-Brücke in dio_manager | wireless/receiver_bridge/*, hook/wireless/dio_bridge_*.c | **noch zu entwerfen** | Gleiche Grundstruktur wie MHI2Q, aber anders übersetzt und mit verschobenen Feldern. Von Lukas 22 Ankerstellen sind auf MHI2 jetzt 15 zugeordnet (Tabelle in MMI_Erkenntnisse.md). Offen: CDIOController::init, SI-Dienst (heißt hier CSmartphoneLauncherService: Vtable, setup, notify), iAP2-Teile (Standort, Now Playing; MHI2 nutzt PPS statt Cinemo) und alle CDIOManager-Feldabstände im C-Code (rund 5.100 Zeilen). |
| Dienst (wireless-daemon, Rust) | wireless/daemon | **baufertig, unverändert** | MFi-Zugriff (/dev/i2c8, 0x11) passt. Verhalten neben mm-ipod ungeprüft. |
| WLAN-Latenz-Patch | wireless/driver_re | entfällt vorerst | Passt nicht zu diesem Treiber; nicht nötig für die Grundfunktion. |
| Java-Oberfläche | java_patch, tools/java | **noch zu entwerfen** | Lukas Jar läuft auf MHI2 nicht (469 offene Verweise). Basis soll top11r sein. Stationstasten-Entwurf: arbeit/java/port/. |
| Geräteverwaltung für Wireless (Java) | TransportDevicePolicy, TransportDevicePatch | **noch zu entwerfen** | Setzt Klassen voraus, die MHI2 nicht hat. |
| Freier App-Start (Stationstasten) | hook/media/media_nav_hook.c, hook/framework/bus_protocol.h | **Entwurf vorhanden (nativ)** | Aufrufweg geklärt (0x14a938 → 0x14a25c → 0x13a5a4). Adresse wird über den Bus vorgegeben und beim nächsten RequestUI eingesetzt; Schalter `-DCARPLAY_TARGET_MHI2_K3346`. Java-Gegenseite und Buskonstante in CarplayBus fehlen. |
| Hook-Rahmen in dio_manager | hook/framework/* | **noch zu entwerfen** | Lukas Rahmen startet über die Cinemo-iAP2-Schicht, die es im MHI2-dio_manager nicht gibt (hier libiap2client + PPS, iAP2 läuft in mm-ipod). Startpunkt und iAP2-Zugang müssen neu gewählt werden. Betrifft App-Liste, Now Playing, Zielführung. |
| Installer (M.I.B.) | scripts/prepare_install.sh, install_MoreIncredibleBash | **noch zu entwerfen** | Firmware-Erkennung, Profil-Datei si_profile.py, Rückweg. Nicht angefasst. |

## Was im Arbeitsbaum geändert ist
Alles steht als ein Patch in `arbeit/port_mhi2_patches/0001-mhi2-k3346-anpassungen.patch` (gegen ac6817a; Anwendung reproduziert).
1. `hook/wireless/media.c`, `wireless_hook.c`: Feld-Abstände der AirPlay-Sitzung (−8 bzw. +8, siehe Abschnitt 4 der Erkenntnisse).
2. `wireless/graft/graft.c`, `btstack_patcher.py`: zwei Hook-Befehle (#0x6d0, #0x3f8).
3. `si_wireless_patcher.py`: Zielprofil. Ohne `si_profile.py` verhält es sich wie das Original (geprüft: gleiche Adressen auf Lukas Datei).
4. `wireless/si/si_layout.h` (neu), `si_native.c`, `si_runtime_guard.*`: alle Strukturabstände als benannte Werte. Für MHI2Q entsteht derselbe Maschinencode wie vorher (geprüft mit gcc -O2 auf dem Rechner, .text identisch).
5. `build_si_adapter.sh`: nimmt `SI_EXTRA_CFLAGS` an.

Achtung: Die Punkte 1 und 2 sind fest eingetragen, nicht umschaltbar. Dieser Arbeitsbaum baut also nur noch für MHI2 sinnvoll.

## Ablauf, sobald Lizenz und Werte da sind
1. Umgebung starten (Terminal am Mac):
   ```sh
   /Volumes/Lexar/qnx-dev/bin/start-dev
   source /Volumes/Lexar/qnx-dev/env.sh
   status-dev
   ```
2. Arbeitskopie anlegen (nie im Original bauen):
   ```sh
   cp -R "/Volumes/Lexar/KI/Audi MMI/arbeit/port_mhi2" /Volumes/Lexar/qnx-dev/sources/port_mhi2
   cd /Volumes/Lexar/qnx-dev/sources/port_mhi2
   ```
3. Offene Werte für AirPlay-Hook und Bluetooth nachtragen (siehe Tabelle). Vorher ist ein Bau nur für Einzelteile sinnvoll.
4. Bauen (Lukas Skript, 7 Schritte: Graft, SI-Adapter, si_startup, Owner/Runtime, Autoconf, Dienst, Hook):
   ```sh
   export QNX_TOOLCHAIN_VARIANT=rust
   export SI_EXTRA_CFLAGS="-DSI_TARGET_MHI2_K3346 -DSI_MHI2_STATIC_ONLY_ACK"
   ./scripts/build_wireless.sh
   ```
   Das Skript ruft Docker selbst auf. Ob die Variante `rust` für alle C-Schritte passt, ist ungeprüft (Luka nutzt `latest`, `15` oder `8.5`).
5. Prüfen ohne Auto, nur mit den Dateien aus der Sicherung:
   ```sh
   cd "/Volumes/Lexar/KI/Audi MMI"
   python3 -B tools/btstack_mhi2_pruefen.py
   python3 -I tools/si_mhi2_pruefen.py
   ```
   Zusätzlich den Patcher im Profil `mhi2-k3346` auf eine **Kopie** von smartphone_integrator und btstack anwenden und das Ergebnis mit capstone ansehen (Trampoline, Sprungziele).
6. Erst danach über einen Test am Auto sprechen.

## Am Auto gilt weiter
- Keine Installation, Aktivierung oder Patch-Skripte ohne vorherige Absprache.
- Sicherung liegt in `sicherung/sd_2026-12-24/` (geprüft). Zurückspielen ist nicht erprobt.
- Keine fremden MFi-Schlüssel, `deploy/mfi/identity.pk8` nicht verwenden.
- Audi-Dateien und die Sicherung nicht veröffentlichen.

## Reihenfolge der Restarbeit
1. SI: Bedeutung der Textfelder klären, Umgang mit "Decoder not ready" entwerfen.
2. Empfänger-Brücke in dio_manager für MHI2 entwerfen (größter Block).
3. Offene Bluetooth-Felder.
4. Java auf top11r-Basis: Wireless-Geräteanzeige, dann Stationstasten.
5. Installer und Rückweg.

## Erster Bau am 25.12.2026 (Nachtrag)
Lizenz: Zum Bauen ist eine eigene gültige QNX-6.5-Lizenz nötig; sie liegt beim Bauenden vor. Die Zeilen oben unter "Voraussetzung: Lizenz" und "Nichts hiervon ist gebaut" sind damit überholt.

Ein Befehl baut alles: `"/Volumes/Lexar/KI/Audi MMI/bauen_mhi2.sh"` (startet die Umgebung, baut in `/Volumes/Lexar/qnx-dev/sources/port_mhi2`, Protokoll in `/Volumes/Lexar/qnx-dev/logs/`). Voraussetzung auf dem Mac: `brew install lld`.

Ergebnis: Alle 7 Schritte von Lukas `build_wireless.sh` laufen durch (Variante `rust`). Nur die Schlussprüfung des Hooks brach auf dem Mac ab, weil `readelf` fehlt; dieselbe Prüfung lief in der Linux-Umgebung durch ("8 interposers exported, internals hidden, lab code absent"). `build_hook.sh` nimmt jetzt ersatzweise `llvm-readelf` (ungetestet auf dem Mac).

Dafür nötige Korrekturen an den Bauskripten (im Patch enthalten, 866 Zeilen, Anwendung reproduziert):
- Leere Liste `DOCKER_USER_ARGS` bricht unter bash 3.2 (macOS) ab: vier Skripte.
- `SI_EXTRA_CFLAGS` wurde nicht in den Container gereicht: `build_si_adapter.sh`. Ohne das entsteht still die MHI2Q-Fassung.
- Variante `rust` zugelassen: `build_hook_common.sh`, `build_pairing.py`, `build_opus.py`.
- `HOOK_EXTRA_CFLAGS` (für `-DCARPLAY_TARGET_MHI2_K3346`): `build_hook_common.sh`.
- Ordner `apac_decoder` aus ac6817a ergänzt (unverändert).

Geprüft an den gebauten Dateien: `libsi_adapter.so` enthält die MHI2-Abstände (0x408, 0x418, 0xa6c, 0x3e8 in den si_native-Funktionen); `libcarplay_hook.so` enthält `media_nav_on_override` (MHI2-Schalter aktiv).

Prüfsummen (SHA-256):
```
a0abc2bc09cdf847fbc1fa4279ced6a9868c9578bd37b0cb9a0db01da80977d1  port_mhi2/wireless/graft/out/btstack_graft.bin
b9d5cb153b4027849caede4253a4286b59f8851387548ecfcb59e4f478d73ad6  port_mhi2/build/si-wireless-stage2/libsi_adapter.so
f177f1505448eb380b702a6cf9247958540d50720d665027892f0d8453dbded4  port_mhi2/build/si-wireless-stage2/si_startup
b9d7a05842bdacf74f75a9fa370c2d9bd562a901bf9500dc4e1d1fb5952df79d  port_mhi2/wireless/daemon/target/armv7-unknown-nto-qnx650/release/wireless-daemon
a7643c289cbbc3759c3d04ae727c0fa03d0095de3235c037353839bd3f80272e  port_mhi2/build/wireless/libcarplay_hook.so
15596e564b6d37ab84eb81a308a6a2a52651574b2a6277e276ae13857c0e921d  port_mhi2/build/wireless/libcarplay_apac.so
```

Weiterhin gilt: Nichts davon ist am Gerät gelaufen. Der Hook ist noch Lukas MHI2Q-Empfänger-Brücke mit MHI2-Sitzungsfeldern; Brücke, Hook-Rahmen, Java und Installer sind nicht angepasst. Diese Dateien sind nicht zum Einspielen gedacht.

## Empfänger-Brücke, Stand 25.12.2026 nachts (Nachtrag)
Neu im Arbeitsbaum (im Patch enthalten, noch **nicht** gebaut, weil der Bau nur auf dem Mac läuft):
- `wireless/receiver_bridge/dio_layout.h`: Feldabstände im CDIOManager als Namen. MHI2-Werte mit Belegen im Dateikopf (Empfänger +0x1b0, Anzeigegröße +0x2c4/+0x2c8/+0x2cc/+0x2d0, Warteobjekt +0x1d4 mit Merker +1 und Mutex +0x10, Eigenschaftsplatz +0x234/+0x238). `bridge.c`, `capture_probe.c`, `property_handoff.c` benutzen die Namen; ohne Schalter ergibt sich wieder der Originaltext (geprüft durch Rückersetzung).
- `wireless/receiver_bridge/dio_symbols_mhi2.h` (erzeugt von `tools/dio_mhi2_signaturen.py`): eigene Signaturen für sieben Ankerstellen. `dio_symbols.h` benutzt sie unter `-DDIO_TARGET_MHI2_K3346`.
- Neu gefunden: CDIOController::init = 0x1248a0 (einziger Aufrufer des CDIOManager-Konstruktors 0x142550; Objektgröße 0x350 statt 0x2f0; Rücksprungstellen nach new: 0x1248f8 und 0x124918).
- Prüfung: `test_dio_symbols_mhi2.c` (Host) löst auf dem untersuchten dio_manager alle 25 Adressen der Gruppen A bis E wie erwartet auf ("BESTANDEN").
- Absichtlich offen: Gruppen F bis H (SI-Dienst, iAP2-Standort, Now Playing). Der Resolver bleibt auf MHI2 bei Stufe 9 stehen und meldet "ungültig"; die Brücke wird damit nicht aktiv. Dafür fehlt noch der Entwurf (MHI2 hat CSmartphoneLauncherService und iAP2 über PPS).
- Nicht geprüft: ob die Eingriffe an den Ankerstellen auf MHI2 dieselben Register und Parameter vorfinden wie auf MHI2Q (z. B. Delegate-Tabelle, Eigenschaftsübergabe).

`bauen_mhi2.sh` setzt jetzt zusätzlich `-DDIO_TARGET_MHI2_K3346 -DDIO_MHI2_STATIC_ONLY_ACK`. Der nächste Lauf muss zeigen, ob der Hook damit übersetzt.

## Empfänger-Brücke, Stand 25.12.2026 ca. 2:00 Uhr (Nachtrag 2, ersetzt die Aussage "bleibt bei Stufe 9 stehen")
- **Gebaut:** Der Bau läuft jetzt über den Bau-Wächter (`bau_waechter.sh`, im Terminal gestartet; Anfrage über `/Volumes/Lexar/qnx-dev/logs/bau_anfrage.txt`, Status in `bau_status.txt`). Letzter Lauf 01:58 Uhr: alle 7 Schritte, Schlussprüfung bestanden, Rückgabewert 0. `bauen_mhi2.sh` gibt jetzt den echten Rückgabewert zurück (vorher immer 0).
- **Gruppe F (Smartphone-Dienst) zugeordnet:** Klasse `CSmartphoneLauncherService`, Vtable 0x19cc30. Platz 0 = init 0x147e68, Platz 1 = setup 0x1491ac, Benachrichtigung = Platz 15 (0x147bd0; bei Luka Platz 14), ihr Thunk `sub r0, r0, #44` in Platz 25 (0x19cc94 → 0x147bc8), Zustand 0x147460, SharedPtr-Zuweisung 0x1157e0. Felder im Dienstobjekt: Manager +0x74 (Luka +112), Client +0x218 und Gerät +0x248 wie bei Luka.
  Unsicher: Dass Platz 15 die Benachrichtigung ist, schließe ich aus dem gleichen Thunk-Abstand 44 und der Form (self, Ereignis 0..5). Was `setup` (Platz 1) auf MHI2 genau tut, ist nicht untersucht.
- **Gruppen G und H (Standort, Now Playing) gibt es auf MHI2 nicht** (kein CIAP2ServiceCinemo). `si_transport.c` hängt sie dort nicht ein; `build_hook.sh` verlangt `si_location_install` nur ohne MHI2-Schalter.
- **Sperre:** Der Resolver löst A bis F auf, meldet aber weiter "ungültig" (Stufe 12), solange nicht `-DDIO_MHI2_BRIDGE_ACTIVE` gesetzt ist. `bauen_mhi2.sh` setzt das nicht. Der gebaute Hook aktiviert die Brücke also nicht.
- **Eingriffe geprüft:** Die Abfänger (kill, interfaceName, operator new, SetDelegate) arbeiten über Aufrufparameter und Rücksprungadresse, nicht über Register. Angepasst: Objektgröße 0x350 statt 0x2f0 in der new-Prüfung. Die Kopierfolge am Anfang von `AirPlayReceiverServerSetDelegate`, die der Schutz vor dem Einhängen vergleicht, ist in der untersuchten libairplay.so byte-gleich (0x1c6b8).
- **Test:** `test_dio_symbols_mhi2.c` prüft 33 Adressen (A bis F) auf dem untersuchten dio_manager: BESTANDEN, gesperrt wie vorgesehen; mit `-DDIO_MHI2_BRIDGE_ACTIVE` gültig.
- **Offen:** Bedeutung von setup/notify auf MHI2 im Detail, CPRX-Protokoll und Start/Stopp-Ablauf der Brücke gegen das MHI2-Programm, Ersatz für Standort und Now Playing, Hook-Rahmen, Java, Installer. Nichts am Gerät gelaufen.

## Empfänger-Brücke und Hook-Rahmen, Stand 25.12.2026 ca. 2:10 Uhr (Nachtrag 3)
**Belegt (Protokolltexte im Programm):**
- Vtable-Platz 1 des Dienstes (0x1491ac) ist `setupService`: liest den iAP2-PPS-Pfad, schaltet die USB-Rolle um (`/ramdisk/pps/device/usb_ctrl%u`, "USB Role Swap") und meldet den Zustand. Lukas Ersatz (kein Rollentausch, nur Zustand 1 melden) passt dazu. Zustand 1 heißt auch hier `SERVICESTATE_SETUP_COMPLETED`.
- Platz 15 (0x147bd0) ist `onEvent_notify` ("<AirPlayStatus> Operation outcome"). Die Zuordnung der Benachrichtigung ist damit belegt, nicht mehr nur erschlossen.
- Der Weg zum ASI-Client ist derselbe wie bei Luka: Client = Dienst+0x218, Registrierung = Client[1], Ziel = Registrierung[Registrierung[1]+18].

**Geändert:** Die Client-Schnittstelle hat auf MHI2 eine Methode mehr (Ergebnis des CarPlay-Kompatibilitätstests `testService`, Platz 4). Dadurch liegt der Neustart auf Platz 6 statt 5. `si_state.c` nimmt Größe und Plätze jetzt aus `dio_layout.h` (MHI2: 9 Einträge, Abbau 5, Neustart 6; Platz 4 bleibt original). Platz 5 = Abbau ist nur erschlossen. Lukas Test `test_si_state_publisher.c` läuft in beiden Varianten durch. Bau 02:06 Uhr: Rückgabewert 0.

**Hook-Rahmen (nur Befund, kein Code):** Lukas Rahmen startet beim ersten Cinemo-Aufruf (`CinemoCreateIAP`) und schickt iAP2-Nachrichten über `ICinemoIAP_SendIAP2`; für zusätzliche Funktionen vergrößert er Cinemos Identifikationspuffer. Das gibt es im MHI2-dio_manager nicht. Hier gilt:
- dio_manager bindet `libiap2client.so.1` ein und ruft nur `iap2_connect`, `iap2_disconnect`, `iap2_eap_*`, `iap2_gps_data_send`. Als Startpunkt bietet sich `iap2_connect` an (abfangbar wie bei Luka die Cinemo-Grenze).
- Zum Senden gibt es in derselben Bibliothek `iap2_raw_msg_send`, außerdem `iap2_app_launch(_ext)`, `iap2_nowplay_*`, `iap2_vehicle_update` (per dlsym erreichbar; Parameter noch nicht bestimmt).
- Die iAP2-Identifikation baut nicht dio_manager, sondern der QNX-Treiber (`ipod-drvr-iap2.so` in mm-ipod) aus der Textdatei `mm/iap2.cfg`: Abschnitte `[nowplaying]`, `[location]`, `[telephony]`, `[power]` sind an; `[eap]`, `[vehicle]`, `[hid]` auskommentiert. Zusätzliche Funktionen wären hier also eine Konfigurationsfrage, kein Speichereingriff. Ob der Treiber Zielführungsnachrichten (RouteGuidance) kennt, ist offen; im Treiber finden sich nur `RequestAppLaunch`, `applaunch`, `carplay`, `TransportSupportsCarPlay`.
- Now Playing und Standort laufen auf MHI2 bereits original über diesen Treiber; Lukas Ersatz dafür wird nicht gebraucht, solange iAP2 im WLAN-Betrieb über denselben Treiber läuft. Genau das ist die offene Kernfrage: Lukas Dienst spricht iAP2 über Bluetooth selbst; wie das mit mm-ipod zusammengeht, ist nicht untersucht.

## Stand 25.12.2026 ca. 7:55 Uhr (Nachtrag 4)
**Bluetooth-Eingriff offline angewendet (nur auf einer Kopie in /tmp):** Der Patcher aus dem Arbeitsbaum hat den gebauten Blob (`btstack_graft.bin`, 17.432 Bytes) in eine Kopie von dem untersuchten btstack eingesetzt. Ergebnis: neues Segment bei 0x519000 (Blob ab 0x519200), Zustandsbereich 0x51e000. In der Originaldatei ändern sich 12 Bytes (ELF-Kopf und die zwei Befehle). Beide Sprünge führen an die Einsprünge des Blobs (0x120e4c → 0x51c1e0, 0x12e568 → 0x51c1bc), die Einsprünge führen die ersetzten MHI2-Befehle aus (`ldrb r3, [r5, #0x6d0]`, `strb r0, [r6, #0x3f8]`) und springen auf 0x120e50 bzw. 0x12e56c zurück. Der Kandidat liegt nur in /tmp und ist nicht für das Gerät gedacht. Dass `check` die gepatchte Datei ablehnt, ist Absicht (erwartet das Original).

**Wie Lukas Dienst mit iAP2 umgeht (aus docs/wireless-carplay/IAP2_DAEMON.md):** Der Rust-Dienst führt iAP2 selbst (Bluetooth-RFCOMM über den btstack-Eingriff, danach über den WLAN-Tunnel) und braucht dafür den iAP2-Stapel des Geräts nicht. Now Playing und Standort reicht er über die Brücke an dio_manager weiter. Die frühere "Kernfrage" (Zusammenspiel mit mm-ipod) entschärft sich damit: mm-ipod wird für die Wireless-Sitzung nicht gebraucht; offen ist nur, ob beide sich am MFi-Chip stören.

**Now Playing auf MHI2 (Befund):** dio_manager hat dieselben Ereignisklassen wie bei Luka (`CIAP2ClientEvent_UpdateNowPlayingTrackInfo`, `…PlaybackInfo`, `…ElapsedTime`). Sie sind hier aber anders gebaut: leere Ereignisse werden über kleine Erzeuger angelegt (Track 0x17a750, Größe 0x110; Playback 0x17a6d8, 0xc0; ElapsedTime 0x17a660, 0x20; Konstruktoren 0x17a70c / 0x17a694 / 0x17a624) und vom PPS-Leser (`CPPSIpodAP2EventReader`, `/ramdisk/pps/iap2?delta,wait`) gefüllt. Lukas drei Einspeiseroutinen gibt es in dieser Form nicht. Nächster Schritt: Aufrufer der Erzeuger und den Versandweg bestimmen; alternativ die Daten als PPS-Objekt bereitstellen, das der Original-Leser ohnehin liest.

**Standort auf MHI2 (Befund):** dio_manager ruft `iap2_gps_data_send(handle, NMEA-Text)` aus libiap2client auf (0x1f20: zweiter Parameter ist ein nullterminierter Text). Das lässt sich im Hook abfangen und an den Dienst weiterreichen (`wireless_iap2_nmea`). Nicht umgesetzt: Es ist offen, ob dio_manager den Standort ohne verbundene iAP2-Sitzung überhaupt sendet; außerdem müsste Lukas feste Exportliste des Hooks erweitert werden.

## Now Playing und Standort auf MHI2, Stand 25.12.2026 ca. 8:15 Uhr (Nachtrag 5, nur Befund)
**Now Playing: Einspeisen über die Ereignisse ist der tragfähigere Weg** (kein Umweg über PPS nötig, gleiche Idee wie bei Luka, aber andere Aufrufe):
- Der PPS-Leser (0x16d2ac) hält einen Vermittler unter Leser+0x44. Dessen Felder +8 und +0x10 sind die Registrierung des Empfängers (wie Lukas `registration`), +0x18 und +0x1c sind die gerade gesammelten Ereignisse für Titel und Wiedergabe.
- Titel: `0x16fe20(vermittler)` liefert die Infostruktur im Ereignis (legt es bei Bedarf über 0x17a750 an), danach werden Texte gesetzt, dann `0x16fdd8(vermittler)` zum Absenden. Die Infostruktur ist ein Feld aus sechs `UnicodeString8` zu je 40 Bytes in dieser Reihenfolge: Titel, Dauer, Album, Interpret, Genre, Komponist (Tabelle 0x19e6d0; Setzer ist jeweils `UnicodeString8::operator=`).
- Wiedergabe: `0x16fda0` / `0x16fd58`, vier Texte: Status, Zufall, Wiederholen, App-Name (Tabelle 0x19e6a0).
- Laufzeit: `0x16fd28(vermittler, Millisekunden)`; diese Routine ist befehlsgleich mit Lukas Signatur NP_ELAPSED.
- Unterschied zu Luka: Alle Werte sind hier **Texte**, so wie sie im PPS stehen (Dauer als Zahltext, Status als "Playing"/"Paused" usw. laut dio_manager.json). Lukas Routinen übergeben eine feste Struktur mit Zahlen. `now_playing.c` braucht deshalb eine eigene MHI2-Fassung; Lukas Vermittler-Kopie (6 Worte) ist zu klein, hier werden mindestens 8 Worte gebraucht.
- Noch nicht bestimmt: wie die Registrierung (+8, +0x10) für das eigene Verwaltungsobjekt gewonnen wird (bei Luka aus manager+16) und die Auflöseroutine dazu (Kandidat 0x11d734, vom Versand 0x11f71c aufgerufen). Deshalb noch kein Code.

**Standort:** Die einzige Aufrufstelle von `iap2_gps_data_send` ist 0x15f484 in der Routine 0x15f3f0. Sie sendet nur, wenn das iAP2-Handle (erstes Feld des Objekts) gesetzt ist, also nur bei verbundener USB-iAP2-Sitzung. Im WLAN-Betrieb käme der Aufruf nie. Ein reines Abfangen der Bibliotheksfunktion reicht daher nicht; nötig ist wie bei Luka ein Eingriff eine Ebene höher (Aufrufer 0x15fb18, Schleife über die NMEA-Sätze). Nicht umgesetzt.

## Minimaltest: Start/Stopp, Startkette, WLAN, Stand 25.12.2026 ca. 8:40 Uhr (Nachtrag 6)
**1. Start/Stopp der Brücke (statisch geprüft):**
- `startAirPlayCommPlugin` (0x13b1b4) hat dieselbe Form wie bei Luka: (Manager, Zahl), startet den "AirPlayThread" über das Thread-Objekt Manager+0x190. Lukas Aufruf `start_airplay_fn(manager, 0)` passt. Die Prüfung "läuft schon" liest Manager+0x1b0 (Thread-Objekt+0x20, bei Luka +0x148+0x20 = +0x168).
- Anzeigegröße: Die Brücke setzt sie nur, wenn das MMI sie noch nicht gesetzt hat; Tabelle 0x14a1f8 kennt Modus 0 bis 2.
- Alle fest eingetragenen Programmadressen in `bridge.c` und `capture_probe.c` stehen in reinen Laborzweigen (15 Stellen, geprüft über die Präprozessor-Bedingungen). Im Hook-Quelltext gibt es keine.
- Stopp/Leerlauf laufen über Bibliotheksaufrufe von libairplay (gleiche Version 210.81), nicht über dio_manager-Adressen.
- Nicht geprüft: das Verhalten zur Laufzeit; CPRX-Protokoll zwischen Dienst und Brücke ist unverändert Lukas Code.

**2. Startkette:**
- Pfade aus Lukas Skripten gegen die Sicherung: vorhanden sind `/mnt/app/eso/bin/apps/{dio_manager,btstack,smartphone_integrator}`, `/mnt/app/eso/lib/libairplay.so`, `/mnt/app/armle/usr/sbin/mdnsd`, `/etc/eso/production/{framework,dio_manager,smartphone_integrator}.json`, `pf*.conf`, `/mnt/app/root/lib-target`. Neu anzulegen: `/mnt/app/root/hooks`.
- Der CarPlay-Eintrag in `smartphone_integrator.json` hat auf MHI2 zwei Abweichungen von Lukas Vorlage: `decoderUse: true` und zusätzlich `skipDeviceTest: false`; `portResetTime` fehlt. Lukas `carplay_child.json` darf deshalb nicht übernommen werden. Neu: `deploy/smartphone_integrator/carplay_child_mhi2_k3346.json` (aus der untersuchten Datei abgeleitet; geändert nur exec, path, stopTimeout, cleanupScript, restartDelay) und `carplay_child_stock_mhi2_k3346.json` (Original für den Rückweg).
- **Autostart passt nicht:** Lukas `rc_local_manage.sh` sucht in `boot.sh` die Zeile `startup.sh &`. Auf MHI2 steht dort `sh /etc/boot/startup.sh` (ohne `&`), `rc.local` gibt es nicht. Probelauf auf einer Kopie: preflight und install lehnen ab (rc=1), die Datei bleibt byte-gleich. Für MHI2 muss der Autostart neu entschieden werden (siehe Frage im Chat).

**3. WLAN-Zugangspunkt:**
- Gleicher Aufbau wie auf MHI2Q: `startup.sh` bringt `uap0` als Zugangspunkt hoch (<MMI-Adresse>/24), `connectionmanager` schreibt die Konfiguration, `/eso/telephone/start-ap.sh` wendet sie mit `uaputl sys_config` an. `uaputl` kennt `sys_cfg_custom_ie` (nötig für das Apple-Element im WLAN-Signal).
- Der WLAN-Treiber ist eine andere Datei als Lukas `stock.so`; sein Treiber-Patch (Latenz) bleibt außen vor.
- Nicht geprüft: ob der Zugangspunkt nur läuft, wenn der WLAN-Hotspot im MMI eingeschaltet ist, welcher Kanal benutzt wird, und der Durchsatz. Das zeigt erst das Gerät.

## Installer, Stufe 0 (Nachtrag 7, 25.12.2026 ca. 9:00 Uhr)
Neuer Ordner `arbeit/installer_mhi2/` mit einer reinen Zustandsprüfung für M.I.B. (liest nur; Einzelheiten und Stufenplan in `arbeit/installer_mhi2/LIESMICH.md`). Vorgabe für die Bedienung: kein Konsolenzugang, nur Skriptstart über M.I.B.; Autostart später über das HMI-Startskript (Weg B). Geplant: geänderte Programme am Rechner erzeugen, auf dem Gerät nur prüfen, sichern, tauschen.
Hinweis aus dem vorhandenen MHI2-Projekt (repos/mhi2-aug22-carplay): Dessen Installer geht davon aus, dass dem Gerät sed, awk, find und dirname fehlen. In der Sicherung liegen sie unter `/mnt/app/armle/usr/bin`. Die Zustandsprüfung klärt, was im M.I.B.-Skript tatsächlich erreichbar ist.
