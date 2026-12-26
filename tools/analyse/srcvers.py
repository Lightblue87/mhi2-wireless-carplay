exec(open('tools/analyse/q2.py').read().split('a=ex[')[0])
hits=[(a,n) for a,t,n in g['calls'](0x1000,g['text_end']-0x1000) if n=='TXTRecordSetValue' or t==ex.get('TXTRecordSetValue')]
print(len(hits),'Aufrufe von TXTRecordSetValue')
for a,_ in hits: print('---',hex(a)); dis(a-28,a+12)
print("=== STR")
base=0x1d4e0+8+struct.unpack_from('<I',d,0x1d4d4+8+0x458)[0]
for a,_ in hits:
    for p in range(a-32,a,4):
        w=struct.unpack_from('<I',d,p)[0]
        if w&0xfffff000==0xe59f1000:
            v=struct.unpack_from('<I',d,p+8+(w&0xfff))[0]; print(hex(a),cstr((base+v)&0xffffffff),'| davor',d[a-16:a].hex(),'danach',d[a+4:a+12].hex())
