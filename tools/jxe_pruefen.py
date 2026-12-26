import sys,re,subprocess
d=open(sys.argv[1],'rb').read()
repo='repos/mib2q-carplay-rgi'
def git(*a): return subprocess.run(['git','-C',repo,*a],capture_output=True,text=True,timeout=120).stdout
files=[f for f in git('ls-tree','-r','--name-only','HEAD','java_patch').split() if f.endswith('.java')]
imports={}
for f in files:
    for m in re.findall(r'^import\s+(?:static\s+)?([\w.]+);',git('show','HEAD:'+f),re.M):
        if m.startswith(('de.','org.dsi')): imports.setdefault(m,set()).add(f.split('/')[-1])
own={f[len('java_patch/'):-5].replace('/','.') for f in files}
miss=[c for c in imports if c.replace('.','/').encode() not in d]
print('Dateien',len(files),'Audi-Klassen importiert',len(imports),'nicht gefunden',len(miss))
for c in sorted(miss): print(' FEHLT',c,sorted(imports[c])[:3])
print('Preset:',{c.split('.')[-1]:c.replace('.','/').encode() in d for c in imports if 'reset' in c})
