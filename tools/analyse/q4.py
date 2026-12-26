exec(open(__import__('os').environ['HOME']+'/q2.py').read().split('a=ex[')[0])
import struct
lit={}
for p in range(0x1000,g['text_end'],4):
    w=struct.unpack_from('<I',d,p)[0]
    if w&0xffff0000==0xe59f0000: lit[(w>>12)&15]=(p,struct.unpack_from('<I',d,p+8+(w&0xfff))[0])
    elif w&0x0ffffff0==0x008f0000|0 or w&0xfff00ff0==0xe0800000|0 or (w>>20)==0xe08 and ((w>>16)&15)==15:
        r=w&15
        if (w>>16)&15==15 and r in lit and p-lit[r][0]<0x200 and cstr((p+8+lit[r][1])&0xffffffff)=='srcvers':
            print('srcvers bei',hex(p)); dis(p-24,p+40)
