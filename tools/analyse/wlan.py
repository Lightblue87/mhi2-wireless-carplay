import sys; sys.path.insert(0,'repos/mib2q-carplay-rgi/deploy/binpatch')
import wifi_runtime as w
raw=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b23_devnp-mrvl_wlan-sdiorm.so','rb').read()
try: r=w.resolve_driver(raw); print('OK' if r else r, str(r)[:600])
except Exception as e: print('FEHLER',type(e).__name__,e)
