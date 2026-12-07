import struct,pathlib
def chunks(f):
 b=f.read_bytes();i=32;r={}
 while i<len(b):
  k,n=struct.unpack_from('<8sI',b,i);i+=12
  assert k not in r and i+n<=len(b)
  r[k]=b[i:i+n];i+=n
 return r
for f in sorted(pathlib.Path('/work/ddv-cvp1/los/acdbdata/MTP').glob('*.acdb')):
 a=chunks(f);b=chunks(pathlib.Path(str(f).replace('/los/','/evo/')))
 print(f.name,[(k.decode(),len(a.get(k,b'')),len(b.get(k,b''))) for k in sorted(a.keys()|b.keys()) if a.get(k)!=b.get(k)])
import xml.etree.ElementTree as ET,hashlib
P=pathlib.Path
def props(chunk,d):
 result={}
 for dev,p,o in struct.iter_unpack('<III',chunk[b'DPROPLUT'][4:]):
  if dev!=d:continue
  data=chunk[b'DATAPOOL'];n=struct.unpack_from('<I',data,o)[0]
  assert o+4+n<=len(data) and p not in result
  result[p]=data[o+4:o+4+n]
 return result
for kind,ids in [('Handset',[7,41,4]),('Speaker',[14,43,11])]:
 a,b=[chunks(P(t)/'acdbdata/MTP'/('MTP_'+kind+'_cal.acdb')) for t in ['los','evo']]
 for d in ids:
  x,y=props(a,d),props(b,d)
  print('ACDB',d,'properties changed',list(hex(p) for p in x.keys()|y.keys() if x.get(p)!=y.get(p)))
  for table in [x,y]:
   print('  0x113af',hex(struct.unpack('<I',table[0x113af])[0]),'pairs',list(struct.iter_unpack('<I',table.get(0x113a9,b''))))
  assert x[0x113af]==y[0x113af]
  if d not in (7,14):assert struct.pack('<I',ids[0]) in y[0x113a9]
def paths(t):
 return {p.get('name'):ET.tostring(p).strip() for p in ET.parse(t+'/mixer_paths.xml').getroot().findall('path')}
a,b=paths('los'),paths('evo')
print('Mixer changes',sorted(k for k in a.keys()|b.keys() if a.get(k)!=b.get(k)))
for k in ['voice-dmic-ef','voice-speaker-dmic-ef','handset-mic','voice-speaker-mic']:assert a[k]==b[k]
for t in ('los','evo'):
 for f in sorted((P(t)/'acdbdata/MTP').glob('*.acdb')):print(hashlib.sha256(f.read_bytes()).hexdigest(),f)
