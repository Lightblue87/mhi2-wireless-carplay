#!/usr/bin/env python3
"""POSIX-cksum (wie QNX `cksum`): gibt "crc groesse" aus. Aufruf: posix_cksum.py datei..."""
import sys
T=[]
for i in range(256):
    c=i<<24
    for _ in range(8): c=((c<<1)^0x04C11DB7)&0xffffffff if c&0x80000000 else (c<<1)&0xffffffff
    T.append(c)
def cksum(b):
    c=0
    for x in b: c=((c<<8)&0xffffffff)^T[(c>>24)^x]
    n=len(b)
    while n: c=((c<<8)&0xffffffff)^T[(c>>24)^(n&0xff)]; n>>=8
    return (~c)&0xffffffff
if __name__=='__main__':
    for p in sys.argv[1:]:
        b=open(p,'rb').read(); print(cksum(b),len(b),p)
