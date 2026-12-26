exec(open('tools/analyse/q2.py').read().split('a=ex[')[0])
a=ex['AirPlayReceiverSessionScreen_ProcessFrames']
for x in md.disasm(d[a:a+sz['AirPlayReceiverSessionScreen_ProcessFrames']],a):
    t=x.op_str
    if ('[sp, #0x54]' in t) or re.search(r'#(0x48|0x4c|0x50|0x58|0xc8|0xd0)\b',t): print(hex(x.address),x.mnemonic,t)
