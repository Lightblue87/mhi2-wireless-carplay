#!/usr/bin/env python3
"""Pakettests mit kuenstlichen Dateien, ohne QNX, MMI oder persoenliche Daten."""
import hashlib
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
import zipfile

REPO = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('sd_paket', REPO/'tools/sd_paket.py')
sd = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sd)


def put(root, path, body=b'test\n'):
    p = root/path
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(body)
    return p


def lst(root, path, rows):
    put(root, path, ''.join(f'{name} {len(body)} {hashlib.sha256(body).hexdigest()}\n'
                            for name, body in rows.items()).encode())


class PaketTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix='sd-paket-test-')
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.i = self.root/'installer'
        self.card = self.root/'karte'
        for name in ('custom.sh', 'command.sh'):
            put(self.i, 'mod/'+name)
        for name in (*sd.SCRIPTS, 'stock.lst', 'wcp_sum'):
            put(self.i, 'mod/wcp/'+name)
        lst(self.i, 'mod/wcp/stufe1a.lst', {'btstack.neu': b'bt-neu', 'btstack.stock': b'bt-stock'})
        put(self.i, 'paket/stufe1d/btstack.neu', b'bt-neu')
        put(self.i, 'paket/stufe1a/btstack.stock', b'bt-stock')
        si = {'si_startup': b'starter', 'libsi_adapter.so': b'adapter',
              'si.stock': b'stock', 'si.wcp': b'wcp'}
        lst(self.i, 'mod/wcp/stufe3.lst', si)
        for src, key in [('si_startup', 'si_startup'), ('libsi_adapter.so', 'libsi_adapter.so'),
                         ('smartphone_integrator.stock', 'si.stock'), ('smartphone_integrator.wcp', 'si.wcp')]:
            put(self.i, 'paket/stufe3/'+src, si[key])
        hook = b'\x7fELFfake-hook'
        rows = {'hooks/libcarplay_hook.so': hook, 'wcp_sum': b'test\n',
                'smartphone_integrator.original.json': b'{}', 'smartphone_integrator.stufe3b.json': b'{ }'}
        for name, body in rows.items():
            put(self.i, 'paket/stufe3b/'+name, body)
        lst(self.i, 'paket/stufe3b/stufe3b.lst', rows)
        put(self.i, 'paket/stufe3b/stufe3b.sh')
        lst(self.i, 'paket/stufe5/stufe5.lst', {'modul': hook, 'zusatz/jars/demo.jar': b'jar'})
        put(self.i, 'paket/stufe5/zusatz/jars/demo.jar', b'jar')
        for name in ('stufe5.sh', 'wcp_sum', 'tasten.conf', 'breitbild.conf'):
            put(self.i, 'paket/stufe5/'+name)
        for name in ('wcp_carplay_einbau.sh', 'wcp_carplay_entfernen.sh', 'wcp_einbau.sh',
                     'wcp_entfernen.sh', 'wcp_tasten.sh', 'wcp_status.sh', 'wcp_protokoll.sh'):
            put(self.i, 'esd/scripts/'+name)
        self.page = b'#'*91+b'\n#\n# Main -> WCP-BEGIN\n#\n'+b'#'*91+b'\nscreen carplay_drahtlos_karte main\n# WCP-END\n\n'
        put(self.i, 'esd/seite.esd', self.page)
        self.launcher = b'#'*91+b'\n#\n# Main -> PATCH AIO\n#\n'+b'#'*91+b'\nscreen patch_unit_aio main\n'
        for name in sd.LAUNCHERS:
            put(self.card, 'esd/'+name, self.launcher.replace(b'\n', b'\r\n'))

    def test_complete_source_is_accepted(self):
        self.assertIn('mod/wcp/smartphone_integrator.wcp', sd.zusammenstellen(self.i))

    def test_missing_binary_stops(self):
        (self.i/'paket/stufe3/si_startup').unlink()
        with self.assertRaises(sd.PaketFehler):
            sd.zusammenstellen(self.i)

    def test_modified_binary_stops(self):
        (self.i/'paket/stufe1d/btstack.neu').write_bytes(b'falsch')
        with self.assertRaises(sd.PaketFehler):
            sd.zusammenstellen(self.i)

    def test_cross_stage_module_mismatch_stops(self):
        lst(self.i, 'paket/stufe5/stufe5.lst', {'modul': b'anderer-hook'})
        with self.assertRaises(sd.PaketFehler):
            sd.zusammenstellen(self.i)

    def test_no_logs_backups_or_markers_are_copied(self):
        for p in ('mod/wcp/STUFE_5_EINBAU', 'mod/wcp/sicherung_geraet/privat',
                  'paket/stufe3b/sicherung_geraet_stufe3b/privat', 'mod/wcp/status_letzter_lauf.log'):
            put(self.i, p, b'NICHT KOPIEREN')
        files = sd.zusammenstellen(self.i)
        self.assertTrue(all(b'NICHT KOPIEREN' not in body for body in files.values()))

    def test_symlink_is_rejected(self):
        p = self.i/'paket/stufe3/si_startup'
        original = p.read_bytes()
        p.unlink()
        target = put(self.root, 'fremd', original)
        p.symlink_to(target)
        with self.assertRaises(sd.PaketFehler):
            sd.zusammenstellen(self.i)

    def test_bad_manifest_paths_are_rejected(self):
        for name in ('../privat', '/privat', '.geheim', 'a/../privat', 'a\\privat'):
            with self.subTest(name=name), self.assertRaises(sd.PaketFehler):
                sd.relativ(name)

    def test_duplicate_manifest_entry_is_rejected(self):
        p = self.i/'mod/wcp/stufe3.lst'
        p.write_bytes(p.read_bytes()+p.read_bytes())
        with self.assertRaises(sd.PaketFehler):
            sd.liste(p)

    def test_launcher_is_idempotent_lf_and_crlf(self):
        for original in (self.launcher, self.launcher.replace(b'\n', b'\r\n')):
            with self.subTest(crlf=b'\r\n' in original):
                once = sd.launcher_einsetzen(original, self.page)
                twice = sd.launcher_einsetzen(once, self.page)
                self.assertEqual(once, twice)
                self.assertEqual(once.count(b'WCP-BEGIN'), 1)
                self.assertIn(b'screen patch_unit_aio main', once)

    def test_unknown_launcher_stops_without_changing_card(self):
        p = self.card/'esd'/sd.LAUNCHERS[0]
        p.write_bytes(b'anderes menue')
        with self.assertRaises(sd.PaketFehler):
            sd.karte_lesen(self.card, self.i)
        self.assertEqual(p.read_bytes(), b'anderes menue')

    def test_existing_destination_is_untouched(self):
        out = self.root/'fertig'
        out.mkdir()
        keep = put(out, 'bestehend', b'behalten')
        with self.assertRaises(sd.PaketFehler):
            sd.schreiben(sd.zusammenstellen(self.i), out, REPO/'docs/SD_KARTE.md')
        self.assertEqual(keep.read_bytes(), b'behalten')

    def test_zip_layout_checksums_offline_help_and_read_only_inputs(self):
        before = {str(p): p.read_bytes() for root in (self.i, self.card)
                  for p in root.rglob('*') if p.is_file()}
        files = sd.zusammenstellen(self.i)
        files.update(sd.karte_lesen(self.card, self.i))
        out = self.root/'fertig'
        sd.schreiben(files, out, REPO/'docs/SD_KARTE.md')
        sd.kartenpruefung(out/'SD-Karte')
        with zipfile.ZipFile(out/'CarPlay-SD-Ergaenzung.zip') as z:
            self.assertIn('mod/custom.sh', z.namelist())
            self.assertIn('esd/Launcher-sda0.esd', z.namelist())
            self.assertIn('CarPlay-Hilfe/Anleitung.md', z.namelist())
            self.assertNotIn('installer/', z.namelist())
            self.assertTrue(all(not name.startswith('/') and '..' not in Path(name).parts for name in z.namelist()))
        self.assertTrue(all(Path(p).read_bytes() == b for p, b in before.items()))
        start = (out/'SD-Karte/CARPLAY-START-HIER.md').read_text()
        self.assertIn('](CarPlay-Hilfe/PAKET_ERSTELLEN.md)', start)
        (out/'SD-Karte/mod/custom.sh').write_bytes(b'defekt')
        with self.assertRaises(sd.PaketFehler):
            sd.kartenpruefung(out/'SD-Karte')
        manifest = json.loads((out/'paket-inhalt.json').read_text())
        self.assertNotIn('sicherung_geraet', str(manifest))


if __name__ == '__main__':
    unittest.main(verbosity=2)
