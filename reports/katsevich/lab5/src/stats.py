"""Расчёт показателей по Ethernet PCAP (little endian, микросекунды). Python 3."""
import struct, collections, statistics, socket
from pathlib import Path
def read(p):
    with open(p,'rb') as f:
        h=f.read(24)
        assert h[:4]==b'\xd4\xc3\xb2\xa1' and h[-4:]==b'\x01\0\0\0'
        while True:
            h=f.read(16)
            if not h: break
            sec,us,n,size=struct.unpack('<4I',h)
            b=f.read(n)
            assert len(b)==n==size
            yield sec*10**6+us,b
def stats(pkts):
    sizes=[len(b) for t,b in pkts]
    print('frames, bytes, min, max, mean:',len(sizes),sum(sizes),min(sizes),max(sizes),round(statistics.mean(sizes),3))
    duration=(pkts[-1][0]-pkts[0][0])/10**6
    if duration:
        print('s, frames/s, bytes/s, load % at 1 Gbit/s:',duration,len(sizes)/duration,sum(sizes)/duration,800*sum(sizes)/duration/1e9)
    cnt=collections.Counter('ARP' if b[12:14]==b'\x08\x06' else {6:'TCP',17:'UDP',1:'ICMP'}[b[23]] for t,b in pkts)
    for k,n in cnt.items():print(k,n,round(100*n/len(pkts),3),'%')
if __name__=='__main__':
    for p in sorted(Path(__file__).parent.glob('*.pcap')):
        print(p.name)
        a=list(read(p));stats(a)
        if p.stem!='ria':continue
        ip=[(t,b) for t,b in a if b[12:14]==b'\x08\x00']
        print('IPv4 frames');stats(ip)
        print('IPv4 lengths:',min(int.from_bytes(b[16:18],"big") for t,b in ip),max(int.from_bytes(b[16:18],"big") for t,b in ip),sum(int.from_bytes(b[16:18],"big") for t,b in ip)/len(ip))
        print('IP #3:',a.index(ip[2])+1,ip[2][1][:64].hex(' '))
        for i,(t,b) in enumerate(a,1):
            if b[12:14]!=b'\x08\x00':print(i,'ARP');continue
            if b[23]==6:
                l=14+4*(b[14]&15)
                src,dst,seq,ack=struct.unpack('!HHII',b[l:l+12])
                if i<=12 or b[l+13]&7 or i>len(a)-5:
                    print(i,socket.inet_ntoa(b[26:30]),src,dst,seq,ack,hex(b[l+13]),int.from_bytes(b[16:18],"big")+14-l-4*(b[l+12]>>4))
            else:print(i,'UDP',len(b))


