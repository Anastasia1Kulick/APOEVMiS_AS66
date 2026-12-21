"""Analyse the recordings created by capture.ps1. Requires Python 3 and TShark."""
import csv
import html
import os
from collections import Counter
from pathlib import Path
import shutil
import statistics
import subprocess
import sys

folder = Path(sys.argv[1] if len(sys.argv) > 1 else '.').resolve()
tool = shutil.which('tshark') or str(Path(os.environ.get('ProgramFiles', ''))/'Wireshark/tshark.exe')
fields = ('frame.number frame.time_epoch frame.len frame.protocols eth.src eth.dst eth.type '
          'ip.version ip.hdr_len ip.dsfield ip.len ip.id ip.flags ip.frag_offset ip.ttl '
          'ip.proto ip.checksum ip.src ip.dst tcp.stream tcp.srcport tcp.dstport tcp.flags '
          'tcp.seq tcp.ack tcp.len icmp.type icmp.ident icmp.seq arp.opcode arp.src.proto_ipv4 '
          'arp.src.hw_mac arp.dst.proto_ipv4 arp.dst.hw_mac').split()

def read(name, display=None):
    cmd = [tool,'-n','-r',str(folder/(name+'.pcapng')),'-T','fields','-E','occurrence=f']
    if display:
        cmd.extend(['-Y', display])
    for key in fields:
        cmd.extend(['-e',key])
    data = subprocess.check_output(cmd,text=True,encoding='utf-8')
    return [dict(zip(fields,line.split('\t'))) for line in data.splitlines()]

def show(title, rows):
    output.append(title+'\n'+'\n'.join(rows)+'\n')

def stats(rows):
    if not rows:
        return ['Нет пакетов в выборке.']
    sizes=[int(r['frame.len']) for r in rows]
    types=Counter((r['frame.protocols'].split(':')[-1] or '?') for r in rows)
    return [f'Кадров: {len(rows)}. Длина кадра в байтах (мин / сред / макс): '
            f'{min(sizes)} / {statistics.mean(sizes):.2f} / {max(sizes)}',
            'Доли по числу кадров (последний распознанный протокол): '+
            ', '.join(f'{k} {v/len(rows):.1%}' for k,v in types.most_common())]
output=[]
web=read('web')
show('Веб-сеанс — весь захват', stats(web))
if len(web)>1:
    span=max(float(r['frame.time_epoch']) for r in web)-min(float(r['frame.time_epoch']) for r in web)
    raw=sum(int(r['frame.len']) for r in web)
    speed=float((folder/'speed.txt').read_text(encoding='ascii').strip())
    if span>0 and speed>0:
        show('Скорость по интервалу между первым и последним кадрами',[
            f'{span:.3f} с; {len(web)/span:.2f} кадр/с; {raw/span:.2f} байт/с',
            f'Оценка загрузки при {speed:g} Мбит/с: {100*8*raw/span/(speed*1e6):.4f}%'])
ip=read('web','ip')
show('IPv4 — размеры кадров и состав',stats(ip))
if len(ip)>=3:
    p=ip[2]
    show('Третий кадр выборки IPv4', [f'{k}: {v}' for k,v in p.items() if v and k.startswith(('frame.','eth.','ip.'))])
for file in ('syn','large','echo'):
    show('Отдельный фильтр захвата: '+file, stats(read(file)))
ping=read('ping','icmp')
show('ICMP: type 8 — запрос, 0 — ответ',[
    f"{p['ip.src']} -> {p['ip.dst']}, type={p['icmp.type']}, id={p['icmp.ident']}, seq={p['icmp.seq']}" for p in ping] or ['Пакеты отсутствуют: проверьте интерфейс loopback.'])
arp=read('arp','arp')
show('ARP: opcode 1 — запрос, 2 — ответ',[
    ' / '.join(p[k] for k in fields[-5:]) for p in arp] or ['Обмен отсутствует. Повторите захват после естественного обновления ARP-кэша.'])
tcp=read('web','tcp.port == 443')
if tcp:
    stream=next((p['tcp.stream'] for p in tcp if int(p['tcp.flags'],16)&0x12==2),tcp[0]['tcp.stream'])
    chosen=[p for p in tcp if p['tcp.stream']==stream]
    show('TCP-сеанс '+stream+' — первые и последние кадры',[
        f"#{p['frame.number']} {p['ip.src']}:{p['tcp.srcport']} -> {p['ip.dst']}:{p['tcp.dstport']} flags={p['tcp.flags']} seq={p['tcp.seq']} ack={p['tcp.ack']} len={p['tcp.len']}"
        for p in (chosen if len(chosen)<=16 else chosen[:10]+chosen[-6:])])
else:
    show('TCP-сеанс',['Нет TCP-пакетов порта 443. Проверьте запуск curl и выбор адаптера.'])
destination=folder/'results.html'
destination.write_text('<meta charset=utf-8><title>ЛР 5 — измерения</title><style>body{margin:3em;font:16px sans-serif}pre{white-space:pre-wrap}</style><h1>ЛР 5. Результаты измерений</h1><pre>'+html.escape('\n'.join(output))+'</pre>',encoding='utf-8')
print(destination)
