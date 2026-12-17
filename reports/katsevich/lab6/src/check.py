"""Проверка структуры Packet Tracer 5.x и адресного плана. Python 3.9+."""
from pathlib import Path
from ipaddress import IPv4Interface
from itertools import combinations
import xml.etree.ElementTree as ET
import zlib
here=Path(__file__).parent
def read(part):
    b=(here/f'part{part}.pkt').read_bytes()
    d=bytes(x^((len(b)-i)&255) for i,x in enumerate(b))
    raw=zlib.decompress(d[4:])
    assert len(raw)==int.from_bytes(d[:4],'big')
    net=ET.fromstring(raw.replace(b'\x03',b'#')).find('NETWORK')
    devices=list(net.find('DEVICES'))
    names=[d.findtext('ENGINE/NAME') for d in devices]
    assert len(names)==len(set(names))
    graph={name:set() for name in names}
    used=set()
    for c in net.findall('LINKS/LINK/CABLE'):
        a,b=[int(c.findtext(key)) for key in ('FROM','TO')]
        for i,k,p in zip([a,b],['FROM','TO'],c.findall('PORT')):
            assert devices[i].findtext('WORKSPACE/LOGICAL/DEV_ADDR')==c.findtext(k+'_DEVICE_MEM_ADDR')
            assert (i,p.text) not in used
            used.add((i,p.text))
            if names[i].startswith('SW'):
                assert p.text.startswith('FastEthernet0/') and 1<=int(p.text.split('/')[1])<=24
            if names[i].startswith('PC'):
                assert p.text=='FastEthernet'
        graph[names[a]].add(names[b])
        graph[names[b]].add(names[a])
    return dict(zip(names,[d.find('ENGINE') for d in devices])),graph
def addresses(d):
    return [IPv4Interface(p.findtext('IP')+'/'+p.findtext('SUBNET'))
            for p in d.findall('.//PORT') if p.findtext('IP')]
d,g=read(1)
pcs=[f'PC{i}' for i in range(1,8)]
assert len(d)==11 and sum(map(len,g.values()))==20
ips={k:addresses(d[k])[0] for k in pcs}
assert len(set(ips.values()))==7 and len({a.network for a in ips.values()})==1
for pc,last,sw in zip(pcs,[30,20,27,16,23,18,31],[1,1,2,2,3,4,4]):
    assert str(ips[pc])==f'6.13.19.{last}/24' and g[pc]=={f'SW{sw}'}
    assert not d[pc].findtext('GATEWAY')
    print(pc,ips[pc],next(iter(g[pc])))
for a,b in combinations(pcs,2):
    reached={a}
    for _ in range(len(d)):
        reached |= set().union(*(g[x] for x in reached))
    assert b in reached
print('LAN: 21/21 pairs in one connected subnet')
d,g=read(2)
assert g=={'R1':{'SW0','R2'},'R2':{'R1','PC2'},'SW0':{'PC1','R1'},'PC1':{'SW0'},'PC2':{'R2'}}
nets={}
for i,x in [(1,1),(2,3)]:
    r=d[f'R{i}']
    conf,start=['\n'.join(l.text for l in r.find(t)) for t in ('RUNNINGCONFIG','STARTUPCONFIG')]
    assert conf==start==(here/f'R{i}.cfg').read_text().strip()
    assert '\nip route ' not in conf and '\nrouter ' not in conf
    assert ('clock rate 64000' in conf)==(i==1)
    wan,lan=addresses(r)
    for p in r.findall('.//PORT'):
        if p.findtext('IP'):
            assert p.findtext('POWER')=='true'
            assert 'ip address '+p.findtext('IP')+' '+p.findtext('SUBNET') in conf
    pc=d[f'PC{i}']
    assert str(wan)==f'192.168.2.{6+i}/24' and str(lan)==f'192.168.{x}.7/24'
    assert str(lan.ip)==pc.findtext('GATEWAY')
    assert str(addresses(pc)[0])==f'192.168.{x}.16/24'
    nets[i]={lan.network,wan.network}
    print('R'+str(i),'Fa0/0',lan,'S0/1/0',wan,'PC gateway OK')
assert len(nets[1]&nets[2])==1
assert all(addresses(d[f'PC{i}'])[0].network not in nets[3-i] for i in (1,2))
print('No route between end LANs. Static checks passed. No live pings performed.')

