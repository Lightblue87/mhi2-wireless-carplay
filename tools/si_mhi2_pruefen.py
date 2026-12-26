#!/usr/bin/env python3
"""Lukas resolve_si mit den von Hand bestimmten MHI2-Adressen ausfuehren (nur lesend).
Prueft die daraus abgeleiteten Schritte. Jeder Fehler wird gemeldet, nichts wird geschrieben."""
import sys, os, importlib.util
base=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
spec=importlib.util.spec_from_file_location('si',base+'/repos/mib2q-carplay-rgi/deploy/binpatch/si_wireless_patcher.py')
si=importlib.util.module_from_spec(spec)
src=open(spec.origin).read()
# MHI2: cleanup haelt das Objekt in r5 statt r4, und der Aufruf liegt weiter hinten
src=src.replace('scan_bls(cln_va, 0xE1A00004, 0x240)','scan_bls(cln_va, 0xE1A00005, 0x240)')
src=src.replace('scan_bls(prep_va, 0xE1A00005, 0x240)','scan_bls(prep_va, 0xE1A00005, 0x300)')
exec(compile(src,spec.origin,'exec'),si.__dict__)
raw=open(base+'/mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b5_smartphone_integrator','rb').read()
A=dict(prepare=0x182284,cleanup=0x182610,connect=0x16546c,carplay_device=0x167da4,publish=0x185b44,record_ctor=0x1680c0,
 upsert=0x17e178,upsert_commit=0x16bae8,remove_phone=0x1682e0,get_state=0x163ae8,enum_conv=0x16ebac,handler_event=0x12af5c,
 chk_app_dev=0x167a10,chk_app_ok=0x167b80,chk_dev_app=0x16774c,job_enqueue=0x142fb4,listener_dispatch=0x165604)
by={h:n for n,h in si.SI_SIGS}
si.find_masked_once=lambda data,hexstr,s,e: A[by[hexstr]]-0x100000   # Dateioffset bei Basis 0x100000
o=si.find_once_bytes   # USB-Re-Arm ausgeklammert: Stelle 0x18285c, Befehl muss neu hergeleitet werden
si.find_once_bytes=lambda d,n: 0x1000 if n.startswith(si.REARM_PRE) else o(d,n)
info,err=si.resolve_si(raw)
print('Fehler:',err)
if info:
    for k,v in info['addrs'].items(): print(k, [hex(x) for x in v] if isinstance(v,list) else hex(v))
