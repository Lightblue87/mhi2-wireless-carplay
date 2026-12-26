#!/usr/bin/env python3
"""Prueft und packt die CarPlay-Ergaenzung fuer eine vorhandene M.I.B.-SD-Karte.

Liest Quellen und Karte nur. Schreibt ausschliesslich in einen NEUEN Zielordner.
Keine Downloads, keine Installation am MMI, keine Aenderung von Prueflisten.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import shutil
import sys
import tempfile
import zipfile

REPO = Path(__file__).resolve().parents[1]
LAUNCHERS = ('Launcher-sda0.esd', 'Launcher-MHIG-sda0.esd')
SCRIPTS = ('absturz.sh', 'grund.sh', 'kern.sh', 'status.sh', 'stufe1b.sh',
           'stufe3a.sh', 'stufe4.sh')


class PaketFehler(Exception):
    pass


def relativ(name):
    p = PurePosixPath(name)
    if not name or p.is_absolute() or '..' in p.parts or '\\' in name:
        raise PaketFehler('Unzulaessiger relativer Dateiname')
    if any(part.startswith('.') for part in p.parts):
        raise PaketFehler('Versteckte Dateien sind keine Nutzdateien')
    return p


def daten(p):
    if p.is_symlink() or not p.is_file():
        raise PaketFehler(f'Fehlt oder ist ein Link: {p.name}')
    return p.read_bytes()


def sha(b):
    return hashlib.sha256(b).hexdigest()


def liste(p):
    rows = {}
    for line in daten(p).decode('utf-8').splitlines():
        if not line.strip():
            continue
        parts = line.split()
        if len(parts) != 3:
            raise PaketFehler(f'Ungueltige Pruefliste: {p.name}')
        name, size, digest = parts
        relativ(name)
        if name in rows or not size.isdigit() or not re.fullmatch('[a-f0-9]{64}', digest):
            raise PaketFehler(f'Ungueltiger Eintrag in {p.name}')
        rows[name] = (int(size), digest)
    if not rows:
        raise PaketFehler(f'Leere Pruefliste: {p.name}')
    return rows


def zusammenstellen(installer):
    """Allowlist statt Kopie eines Arbeitsordners samt Sicherungen/Protokollen."""
    files = {}
    errors = []

    def add(src, dst, expected=None):
        relativ(dst)
        try:
            # Auch ein Link in einem Quell-Unterordner ist nicht zulaessig.
            rel = src.relative_to(installer)
            current = installer
            for part in rel.parts:
                current = current / part
                if current.is_symlink():
                    raise PaketFehler('Symlink')
            b = daten(src)
            if expected and (len(b), sha(b)) != expected:
                raise PaketFehler('Groesse oder SHA-256 stimmt nicht')
            if dst in files and files[dst] != b:
                raise PaketFehler('Widerspruechliches Kopierziel')
            files[dst] = b
        except (PaketFehler, OSError):
            errors.append(f'{src.relative_to(installer).as_posix()} -> {dst}')

    mod = installer/'mod'
    wcp = mod/'wcp'
    for name in ('custom.sh', 'command.sh'):
        add(mod/name, 'mod/'+name)
    for name in (*SCRIPTS, 'stock.lst', 'stufe1a.lst', 'stufe3.lst', 'wcp_sum'):
        add(wcp/name, 'mod/wcp/'+name)

    bt = liste(wcp/'stufe1a.lst')
    si = liste(wcp/'stufe3.lst')
    add(installer/'paket/stufe1d/btstack.neu', 'mod/wcp/btstack.neu', bt['btstack.neu'])
    add(installer/'paket/stufe1a/btstack.stock', 'mod/wcp/btstack.stock', bt['btstack.stock'])
    for source, key in [('si_startup', 'si_startup'), ('libsi_adapter.so', 'libsi_adapter.so'),
                        ('smartphone_integrator.stock', 'si.stock'), ('smartphone_integrator.wcp', 'si.wcp')]:
        add(installer/'paket/stufe3'/source, 'mod/wcp/'+source, si[key])

    for stage in ('stufe3b', 'stufe5'):
        base = installer/'paket'/stage
        rows = liste(base/(stage+'.lst'))
        add(base/(stage+'.lst'), f'mod/wcp/{stage}/{stage}.lst')
        add(base/(stage+'.sh'), f'mod/wcp/{stage}/{stage}.sh')
        for name, expected in rows.items():
            if name == 'modul':
                add(installer/'paket/stufe3b/hooks/libcarplay_hook.so',
                    'mod/wcp/stufe3b/hooks/libcarplay_hook.so', expected)
            else:
                add(base/name, f'mod/wcp/{stage}/{name}', expected)
        if stage == 'stufe5':
            for name in ('wcp_sum', 'tasten.conf', 'breitbild.conf'):
                add(base/name, f'mod/wcp/{stage}/{name}')

    expected_sum = liste(installer/'paket/stufe3b/stufe3b.lst')['wcp_sum']
    for dst in ('mod/wcp/wcp_sum', 'mod/wcp/stufe5/wcp_sum'):
        if dst in files and (len(files[dst]), sha(files[dst])) != expected_sum:
            errors.append(dst+' (falscher SHA-Helfer)')

    for name in ('wcp_carplay_einbau.sh', 'wcp_carplay_entfernen.sh', 'wcp_einbau.sh',
                 'wcp_entfernen.sh', 'wcp_tasten.sh', 'wcp_status.sh', 'wcp_protokoll.sh'):
        add(installer/'esd/scripts'/name, 'esd/scripts/'+name)
    if errors:
        raise PaketFehler('Fehlende oder abweichende Dateien:\n  '+'\n  '.join(errors))
    return files


def launcher_einsetzen(original, seite):
    """Entfernt nur die alte WCP-Seite und fuegt die aktuelle einmalig ein."""
    newline = b'\r\n' if b'\r\n' in original else b'\n'
    d = original.replace(b'\r\n', b'\n')
    s = seite.replace(b'\r\n', b'\n')
    old = rb'#{91}\n#\n# Main[^\n]*WCP-BEGIN.*?# WCP-END\n\n?'
    d = re.sub(old, b'', d, flags=re.S)
    if b'WCP-BEGIN' in d or b'WCP-END' in d:
        raise PaketFehler('Unbekannter vorhandener CarPlay-Menueblock')
    anchor = re.search(rb'\nscreen patch_unit_aio ', d)
    if not anchor:
        raise PaketFehler('M.I.B.-Menueanker fehlt; Launcher nicht automatisch veraendern')
    i = d.rfind(b'#'*91+b'\n#\n', 0, anchor.start())
    if i < 0 or not 0 < anchor.start()-i < 600:
        raise PaketFehler('M.I.B.-Menueanker ist nicht eindeutig')
    out = d[:i]+s+d[i:]
    if out.count(b'WCP-BEGIN') != 1 or out.count(b'WCP-END') != 1:
        raise PaketFehler('CarPlay-Menue nicht eindeutig')
    return out.replace(b'\n', newline)


def karte_lesen(karte, installer):
    page = daten(installer/'esd/seite.esd')
    return {'esd/'+name: launcher_einsetzen(daten(karte/'esd'/name), page)
            for name in LAUNCHERS}


def fertiges_paket(archiv, erwartet):
    """Liest das bereits gebaute Paket, ohne ZIP-Dateien zu extrahieren."""
    if not re.fullmatch('[a-f0-9]{64}', erwartet) or sha(daten(archiv)) != erwartet:
        raise PaketFehler('SHA-256 des ZIPs stimmt nicht mit der angegebenen Prüfsumme überein')
    with zipfile.ZipFile(archiv) as z:
        namen = z.namelist()
        if len(namen) != len(set(namen)):
            raise PaketFehler('Doppelte Dateinamen im ZIP')
        # Die vorhandenen Zielpfade ergeben sich aus dem Quellcode-Stand.
        pfade = {'mod/custom.sh', 'mod/command.sh'}
        pfade.update('mod/wcp/'+name for name in (*SCRIPTS, 'stock.lst', 'stufe1a.lst',
                     'stufe3.lst', 'wcp_sum', 'btstack.neu', 'btstack.stock', 'si_startup',
                     'libsi_adapter.so', 'smartphone_integrator.stock', 'smartphone_integrator.wcp'))
        for stufe in ('stufe3b', 'stufe5'):
            pfade.update(f'mod/wcp/{stufe}/{stufe}.{ext}' for ext in ('sh', 'lst'))
            for name in liste(REPO/f'installer/paket/{stufe}/{stufe}.lst'):
                if name != 'modul':
                    pfade.add(f'mod/wcp/{stufe}/{name}')
        pfade.update(f'mod/wcp/stufe5/{name}' for name in ('wcp_sum', 'tasten.conf', 'breitbild.conf'))
        pfade.update('esd/scripts/'+p.name for p in (REPO/'installer/esd/scripts').glob('wcp_*.sh'))
        fehlend = sorted(pfade.difference(namen))
        if fehlend:
            raise PaketFehler('Pflichtdateien fehlen im ZIP: '+', '.join(fehlend))
        # Menüs, Hilfe und Prüfliste werden für das neue Paket frisch erzeugt.
        return {name: z.read(name) for name in sorted(pfade)}


def schreiben(files, ziel, anleitung):
    if ziel.exists() or ziel.is_symlink():
        raise PaketFehler('Ziel existiert bereits; es wird nichts ueberschrieben')
    if not ziel.parent.is_dir():
        raise PaketFehler('Ziel-Elternordner fehlt')
    # Zuerst ganz in einen neuen temporaeren Nachbarordner schreiben.
    tmp = Path(tempfile.mkdtemp(prefix='.carplay-paket-', dir=ziel.parent))
    try:
        cardroot = tmp/'SD-Karte'
        files = dict(files)
        # Offline-Hilfe ist ebenfalls eine explizite Liste, keine Kopie historischer
        # Arbeitsprotokolle. Relative Dokumentlinks bleiben auf der Karte nutzbar.
        for name in ('SD_KARTE.md', 'Anleitung.md', 'DATEIEN_SD.md',
                     'PAKET_ERSTELLEN.md', 'Funktionsweise.md'):
            files['CarPlay-Hilfe/'+name] = daten(anleitung.parent/name)
        start = daten(anleitung).decode('utf-8')
        start = re.sub(r'\]\(([^)#]+\.md)(#[^)]*)?\)',
                       lambda m: '](CarPlay-Hilfe/'+m[1]+(m[2] or '')+')', start)
        files['CARPLAY-START-HIER.md'] = start.encode('utf-8')
        checksums = ''.join(f'{sha(b)}  {name}\n' for name, b in sorted(files.items()))
        files['CARPLAY-SHA256SUMS.txt'] = checksums.encode()
        for name, b in files.items():
            p = cardroot/name
            p.parent.mkdir(parents=True, exist_ok=True)
            with p.open('xb') as f:
                f.write(b)
            p.chmod(0o755 if name.endswith('.sh') or b[:4] == b'\x7fELF' else 0o644)
        manifest = {n: {'bytes': len(b), 'sha256': sha(b)} for n, b in sorted(files.items())}
        (tmp/'paket-inhalt.json').write_text(json.dumps(manifest, indent=2)+'\n')
        archive = tmp/'CarPlay-SD-Ergaenzung.zip'
        with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
            # ZIP enthaelt DIREKT mod/, esd/ usw., keinen zusaetzlichen Oberordner.
            for name in sorted(files):
                info = zipfile.ZipInfo(name, date_time=(2026, 12, 26, 0, 0, 0))
                info.create_system = 3
                info.external_attr = (cardroot/name).stat().st_mode << 16
                info.compress_type = zipfile.ZIP_DEFLATED
                z.writestr(info, files[name])
        (tmp/'CarPlay-SD-Ergaenzung.zip.sha256').write_text(
            sha(archive.read_bytes())+'  '+archive.name+'\n')
        # rename ersetzt kein bestehendes, nichtleeres Paket; Ziel nochmals pruefen.
        if ziel.exists() or ziel.is_symlink():
            raise PaketFehler('Ziel wurde inzwischen angelegt')
        tmp.rename(ziel)
    finally:
        if tmp.exists():
            shutil.rmtree(tmp)


def kartenpruefung(karte):
    entries = daten(karte/'CARPLAY-SHA256SUMS.txt').decode().splitlines()
    failed = []
    names = set()
    for line in entries:
        try:
            digest, name = line.split('  ', 1)
            relativ(name)
            if name in names or not re.fullmatch('[a-f0-9]{64}', digest):
                raise PaketFehler('Ungueltige Pruefliste')
            names.add(name)
            if sha(daten(karte/name)) != digest:
                failed.append(name)
        except (ValueError, PaketFehler, OSError):
            failed.append('ungueltiger oder fehlender Eintrag')
    if not entries or failed:
        raise PaketFehler('Kartenpruefung fehlgeschlagen: '+', '.join(failed))
    print(f'OK: {len(entries)} Paketdateien auf der Karte stimmen.')


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('aktion', choices=('pruefen', 'bauen', 'kartenpruefung', 'anpassen'))
    parser.add_argument('--installer', type=Path, default=REPO/'installer', help='Vollstaendiger vorbereiteter Installer')
    parser.add_argument('--karte', type=Path, help='Vorhandene M.I.B.-Karte (nur lesen)')
    parser.add_argument('--ziel', type=Path, help='Neuer Ausgabeordner, muss noch fehlen')
    parser.add_argument('--paket', type=Path, help='Vorhandenes vollständiges SD-Paket als ZIP')
    parser.add_argument('--sha256', help='SHA-256 des ZIPs aus einer vertrauenswürdigen Quelle')
    args = parser.parse_args(argv)
    try:
        if args.aktion == 'kartenpruefung':
            if not args.karte:
                parser.error('--karte fehlt')
            kartenpruefung(args.karte)
            return 0
        installer = args.installer.resolve()
        if args.aktion == 'anpassen':
            if not all((args.paket, args.sha256, args.karte, args.ziel)):
                parser.error('anpassen benötigt --paket, --sha256, --karte und --ziel')
            files = fertiges_paket(args.paket, args.sha256)
            installer = REPO/'installer'
        else:
            files = zusammenstellen(installer)
        if args.karte:
            files.update(karte_lesen(args.karte, installer))
        if args.aktion == 'pruefen':
            print(f'OK: {len(files)} Dateien vollstaendig und Prueflisten passend.')
            if not args.karte:
                print('Menue-Dateien noch nicht geprueft: --karte angeben.')
            return 0
        if not args.karte or not args.ziel:
            parser.error('bauen benoetigt --karte und --ziel')
        ziel = args.ziel.resolve()
        for source in (installer, args.karte.resolve()):
            if ziel == source or source in ziel.parents or ziel in source.parents:
                raise PaketFehler('Ausgabe muss ausserhalb von Quellen und Karte liegen')
        schreiben(files, ziel, REPO/'docs/SD_KARTE.md')
        print('FERTIG: CarPlay-SD-Ergaenzung.zip und Ordner SD-Karte erstellt.')
        print('Privates Paket: enthaelt eigene Fahrzeugdateien; nicht auf GitHub hochladen.')
        return 0
    except (PaketFehler, OSError, KeyError, zipfile.BadZipFile) as e:
        print('ABBRUCH: '+str(e), file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
