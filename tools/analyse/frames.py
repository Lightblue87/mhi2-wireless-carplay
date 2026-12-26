exec(open('tools/analyse/q2.py').read().split('a=ex[')[0])
a=ex['AirPlayReceiverSessionScreen_ProcessFrames']
L=list(md.disasm(d[a:a+sz['AirPlayReceiverSessionScreen_ProcessFrames']],a))
for i,x in enumerate(L):
    if x.op_str.endswith('#0x80') and x.mnemonic.startswith('mov') or x.mnemonic in('blx',):
        print('---'); dis(x.address-32,x.address+12)
