# Dateien und Zielpfade auf der SD-Karte

Diese Liste gehört zum aktuellen Installer-Stand. Das Prüfwerkzeug kontrolliert die Nutzdateien gegen die mitgelieferten `*.lst`-Dateien. SHA-256 und Größe stehen in diesen Listen, im fertigen Paket zusätzlich in `CARPLAY-SHA256SUMS.txt` und `paket-inhalt.json`. Die Tabelle enthält keine Gerätekennungen oder Zugangsdaten.

## Bezugsquellen

- Skripte und Vorlagen: `installer/` in diesem Repository.
- Geänderte native Programme, Bibliotheken und eigene Jars: die zum selben Stand gebauten Ausgaben.
- Originale Firmwaredateien und Konfigurationen: die eigene passende Firmware-/Gerätesicherung; keine Dateien anderer Firmwarestände.
- Verwendete externe Jars und Zeichenprogramme: die in der technischen Dokumentation bezeichneten Quellen, in den hier geprüften Fassungen. Die Prüflisten sind verbindlich.
- M.I.B.-Launcher: die **eigene** M.I.B.-Karte; das Werkzeug fügt nur den CarPlay-Menüblock ein.

## Kopierzuordnung

Alle Zielpfade beginnen auf der obersten Ebene der SD-Karte. `installer/` selbst wird nicht als Ordner auf die Karte kopiert.

| Datei im vollständigen Installer | Ziel auf der SD-Karte |
| --- | --- |
| `esd/scripts/wcp_carplay_einbau.sh` | `esd/scripts/wcp_carplay_einbau.sh` |
| `esd/scripts/wcp_carplay_entfernen.sh` | `esd/scripts/wcp_carplay_entfernen.sh` |
| `esd/scripts/wcp_einbau.sh` | `esd/scripts/wcp_einbau.sh` |
| `esd/scripts/wcp_entfernen.sh` | `esd/scripts/wcp_entfernen.sh` |
| `esd/scripts/wcp_protokoll.sh` | `esd/scripts/wcp_protokoll.sh` |
| `esd/scripts/wcp_status.sh` | `esd/scripts/wcp_status.sh` |
| `esd/scripts/wcp_tasten.sh` | `esd/scripts/wcp_tasten.sh` |
| `mod/command.sh` | `mod/command.sh` |
| `mod/custom.sh` | `mod/custom.sh` |
| `mod/wcp/absturz.sh` | `mod/wcp/absturz.sh` |
| `paket/stufe1d/btstack.neu` | `mod/wcp/btstack.neu` |
| `paket/stufe1a/btstack.stock` | `mod/wcp/btstack.stock` |
| `mod/wcp/grund.sh` | `mod/wcp/grund.sh` |
| `mod/wcp/kern.sh` | `mod/wcp/kern.sh` |
| `paket/stufe3/libsi_adapter.so` | `mod/wcp/libsi_adapter.so` |
| `paket/stufe3/si_startup` | `mod/wcp/si_startup` |
| `paket/stufe3/smartphone_integrator.stock` | `mod/wcp/smartphone_integrator.stock` |
| `paket/stufe3/smartphone_integrator.wcp` | `mod/wcp/smartphone_integrator.wcp` |
| `mod/wcp/status.sh` | `mod/wcp/status.sh` |
| `mod/wcp/stock.lst` | `mod/wcp/stock.lst` |
| `mod/wcp/stufe1a.lst` | `mod/wcp/stufe1a.lst` |
| `mod/wcp/stufe1b.sh` | `mod/wcp/stufe1b.sh` |
| `mod/wcp/stufe3.lst` | `mod/wcp/stufe3.lst` |
| `mod/wcp/stufe3a.sh` | `mod/wcp/stufe3a.sh` |
| `paket/stufe3b/hooks/airplay210.profile` | `mod/wcp/stufe3b/hooks/airplay210.profile` |
| `paket/stufe3b/hooks/carplay.env` | `mod/wcp/stufe3b/hooks/carplay.env` |
| `paket/stufe3b/hooks/carplay_cleanup.sh` | `mod/wcp/stufe3b/hooks/carplay_cleanup.sh` |
| `paket/stufe3b/hooks/carplay_monitor.sh` | `mod/wcp/stufe3b/hooks/carplay_monitor.sh` |
| `paket/stufe3b/hooks/carplay_ncm_cleanup.sh` | `mod/wcp/stufe3b/hooks/carplay_ncm_cleanup.sh` |
| `paket/stufe3b/hooks/carplay_processes.sh` | `mod/wcp/stufe3b/hooks/carplay_processes.sh` |
| `paket/stufe3b/hooks/carplay_startup.sh` | `mod/wcp/stufe3b/hooks/carplay_startup.sh` |
| `paket/stufe3b/hooks/dio_manager.json` | `mod/wcp/stufe3b/hooks/dio_manager.json` |
| `paket/stufe3b/hooks/dio_owner_exec` | `mod/wcp/stufe3b/hooks/dio_owner_exec` |
| `paket/stufe3b/hooks/libcarplay_apac.so` | `mod/wcp/stufe3b/hooks/libcarplay_apac.so` |
| `paket/stufe3b/hooks/libcarplay_hook.so` | `mod/wcp/stufe3b/hooks/libcarplay_hook.so` |
| `paket/stufe3b/hooks/opus-LICENSE.txt` | `mod/wcp/stufe3b/hooks/opus-LICENSE.txt` |
| `paket/stufe3b/hooks/pf_airplay.conf` | `mod/wcp/stufe3b/hooks/pf_airplay.conf` |
| `paket/stufe3b/hooks/wcp_merken.sh` | `mod/wcp/stufe3b/hooks/wcp_merken.sh` |
| `paket/stufe3b/hooks/wireless-daemon` | `mod/wcp/stufe3b/hooks/wireless-daemon` |
| `paket/stufe3b/hooks/wireless_autoconf` | `mod/wcp/stufe3b/hooks/wireless_autoconf` |
| `paket/stufe3b/hooks/wireless_boot.sh` | `mod/wcp/stufe3b/hooks/wireless_boot.sh` |
| `paket/stufe3b/hooks/wireless_config_mhi2.sh` | `mod/wcp/stufe3b/hooks/wireless_config_mhi2.sh` |
| `paket/stufe3b/hooks/wireless_runtime` | `mod/wcp/stufe3b/hooks/wireless_runtime` |
| `paket/stufe3b/hooks/wireless_si_runtime.sh` | `mod/wcp/stufe3b/hooks/wireless_si_runtime.sh` |
| `paket/stufe3b/smartphone_integrator.original.json` | `mod/wcp/stufe3b/smartphone_integrator.original.json` |
| `paket/stufe3b/smartphone_integrator.stufe3b.json` | `mod/wcp/stufe3b/smartphone_integrator.stufe3b.json` |
| `paket/stufe3b/stufe3b.lst` | `mod/wcp/stufe3b/stufe3b.lst` |
| `paket/stufe3b/stufe3b.sh` | `mod/wcp/stufe3b/stufe3b.sh` |
| `paket/stufe3b/wcp_sum` | `mod/wcp/stufe3b/wcp_sum` |
| `mod/wcp/stufe4.sh` | `mod/wcp/stufe4.sh` |
| `paket/stufe5/breitbild.conf` | `mod/wcp/stufe5/breitbild.conf` |
| `paket/stufe5/lsd.sh.stock` | `mod/wcp/stufe5/lsd.sh.stock` |
| `paket/stufe5/lsd.sh.wcp` | `mod/wcp/stufe5/lsd.sh.wcp` |
| `paket/stufe5/stufe5.lst` | `mod/wcp/stufe5/stufe5.lst` |
| `paket/stufe5/stufe5.sh` | `mod/wcp/stufe5/stufe5.sh` |
| `paket/stufe5/tasten.conf` | `mod/wcp/stufe5/tasten.conf` |
| `paket/stufe5/wcp_sum` | `mod/wcp/stufe5/wcp_sum` |
| `paket/stufe5/zusatz/bin/altscreen_render` | `mod/wcp/stufe5/zusatz/bin/altscreen_render` |
| `paket/stufe5/zusatz/bin/cursor_render` | `mod/wcp/stufe5/zusatz/bin/cursor_render` |
| `paket/stufe5/zusatz/bin/flag_atlas.rgba` | `mod/wcp/stufe5/zusatz/bin/flag_atlas.rgba` |
| `paket/stufe5/zusatz/bin/maneuver_render` | `mod/wcp/stufe5/zusatz/bin/maneuver_render` |
| `paket/stufe5/zusatz/bin/rgd_blank.png` | `mod/wcp/stufe5/zusatz/bin/rgd_blank.png` |
| `paket/stufe5/zusatz/hmi_jars.sh` | `mod/wcp/stufe5/zusatz/hmi_jars.sh` |
| `paket/stufe5/zusatz/hmi_waechter.sh` | `mod/wcp/stufe5/zusatz/hmi_waechter.sh` |
| `paket/stufe5/zusatz/jars.lst` | `mod/wcp/stufe5/zusatz/jars.lst` |
| `paket/stufe5/zusatz/jars/carplay_hooks.jar` | `mod/wcp/stufe5/zusatz/jars/carplay_hooks.jar` |
| `paket/stufe5/zusatz/jars/coverart_hook.jar` | `mod/wcp/stufe5/zusatz/jars/coverart_hook.jar` |
| `paket/stufe5/zusatz/jars/pdc_hook.jar` | `mod/wcp/stufe5/zusatz/jars/pdc_hook.jar` |
| `paket/stufe5/zusatz/jars/rgd_hook.jar` | `mod/wcp/stufe5/zusatz/jars/rgd_hook.jar` |
| `paket/stufe5/zusatz/jars/touch_cursor.jar` | `mod/wcp/stufe5/zusatz/jars/touch_cursor.jar` |
| `paket/stufe5/zusatz/jars/wcp_bus.jar` | `mod/wcp/stufe5/zusatz/jars/wcp_bus.jar` |
| `paket/stufe5/zusatz/jars/wcp_frist.jar` | `mod/wcp/stufe5/zusatz/jars/wcp_frist.jar` |
| `paket/stufe5/zusatz/jars/wcp_klima.jar` | `mod/wcp/stufe5/zusatz/jars/wcp_klima.jar` |
| `paket/stufe5/zusatz/jars/wcp_karte.jar` | `mod/wcp/stufe5/zusatz/jars/wcp_karte.jar` |
| `paket/stufe5/zusatz/jars/wcp_tasten.jar` | `mod/wcp/stufe5/zusatz/jars/wcp_tasten.jar` |
| `paket/stufe5/zusatz/karte.sh` | `mod/wcp/stufe5/zusatz/karte.sh` |
| `paket/stufe5/zusatz/menue/alle_an.sh` | `mod/wcp/stufe5/zusatz/menue/alle_an.sh` |
| `paket/stufe5/zusatz/menue/alle_aus.sh` | `mod/wcp/stufe5/zusatz/menue/alle_aus.sh` |
| `paket/stufe5/zusatz/menue/ansicht_ergaenzend.sh` | `mod/wcp/stufe5/zusatz/menue/ansicht_ergaenzend.sh` |
| `paket/stufe5/zusatz/menue/ansicht_gleich.sh` | `mod/wcp/stufe5/zusatz/menue/ansicht_gleich.sh` |
| `paket/stufe5/zusatz/menue/auswahl.sh` | `mod/wcp/stufe5/zusatz/menue/auswahl.sh` |
| `paket/stufe5/zusatz/menue/bericht.sh` | `mod/wcp/stufe5/zusatz/menue/bericht.sh` |
| `paket/stufe5/zusatz/menue/bericht_leeren.sh` | `mod/wcp/stufe5/zusatz/menue/bericht_leeren.sh` |
| `paket/stufe5/zusatz/menue/bericht_neu.sh` | `mod/wcp/stufe5/zusatz/menue/bericht_neu.sh` |
| `paket/stufe5/zusatz/menue/bild_1280.sh` | `mod/wcp/stufe5/zusatz/menue/bild_1280.sh` |
| `paket/stufe5/zusatz/menue/bild_1536.sh` | `mod/wcp/stufe5/zusatz/menue/bild_1536.sh` |
| `paket/stufe5/zusatz/menue/bild_1920.sh` | `mod/wcp/stufe5/zusatz/menue/bild_1920.sh` |
| `paket/stufe5/zusatz/menue/bild_aus.sh` | `mod/wcp/stufe5/zusatz/menue/bild_aus.sh` |
| `paket/stufe5/zusatz/menue/protokoll.sh` | `mod/wcp/stufe5/zusatz/menue/protokoll.sh` |
| `paket/stufe5/zusatz/menue/status.sh` | `mod/wcp/stufe5/zusatz/menue/status.sh` |
| `paket/stufe5/zusatz/menue/um_carplay.sh` | `mod/wcp/stufe5/zusatz/menue/um_carplay.sh` |
| `paket/stufe5/zusatz/menue/um_cover.sh` | `mod/wcp/stufe5/zusatz/menue/um_cover.sh` |
| `paket/stufe5/zusatz/menue/um_karte.sh` | `mod/wcp/stufe5/zusatz/menue/um_karte.sh` |
| `paket/stufe5/zusatz/menue/um_klima.sh` | `mod/wcp/stufe5/zusatz/menue/um_klima.sh` |
| `paket/stufe5/zusatz/menue/um_pfeile.sh` | `mod/wcp/stufe5/zusatz/menue/um_pfeile.sh` |
| `paket/stufe5/zusatz/menue/um_pdc.sh` | `mod/wcp/stufe5/zusatz/menue/um_pdc.sh` |
| `paket/stufe5/zusatz/menue/um_tasten.sh` | `mod/wcp/stufe5/zusatz/menue/um_tasten.sh` |
| `paket/stufe5/zusatz/menue/um_zeiger.sh` | `mod/wcp/stufe5/zusatz/menue/um_zeiger.sh` |
| `paket/stufe5/zusatz/menue/zeige_status.sh` | `mod/wcp/stufe5/zusatz/menue/zeige_status.sh` |
| `paket/stufe5/zusatz/menue/zeigen.sh` | `mod/wcp/stufe5/zusatz/menue/zeigen.sh` |
| `mod/wcp/wcp_sum` | `mod/wcp/wcp_sum` |

Die beiden `esd/Launcher-*.esd` werden aus der eigenen Karte ergänzt. Die Offline-Hilfe liegt in `CarPlay-Hilfe/`, der Einstieg in `CARPLAY-START-HIER.md`. Die ZIP-Prüfsumme und `paket-inhalt.json` bleiben neben dem ZIP am Rechner.

## Nicht kopieren oder veröffentlichen

Keine Sicherungsordner, Geräteprotokolle, aktiven Markierungsdateien, Kopplungen, Schlüssel, Zugangsdaten, alten Paketarchive oder lokalen Inventare übernehmen. Das Werkzeug sammelt die Nutzdateien anhand einer festen Liste und lädt nichts zu GitHub hoch.
