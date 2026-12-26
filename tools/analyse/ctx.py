exec(open('tools/analyse/q2.py').read().split('a=ex[')[0])
t0=ex['AirPlayReceiverSessionSetup']
for a,t,n in g['calls'](0x1000,g['text_end']-0x1000):
    if t==t0 or n=='AirPlayReceiverSessionSetup':
        print('call',hex(a))
        for p in range(a-0x400,a,4):
            for x in md.disasm(d[p:p+4],p):
                if re.search(r'#(0xf4|8)\]',x.op_str) and 'sp' not in x.op_str: print(' ',hex(p),x.mnemonic,x.op_str)
