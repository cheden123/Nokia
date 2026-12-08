"""Compare AVB descriptors and every regular vendor file against Video-V4L2 v1."""
from pathlib import Path
import hashlib,re,subprocess as sp,tempfile
def inspect(folder,tmp):
 p=Path(folder)/'vbmeta.img'
 info=sp.check_output(['/tmp/evo-out/host/linux-x86/bin/avbtool','info_image','--image',p],text=True)
 assert re.search(r'Flags:\s+3\b',info)
 desc={}
 for part in re.split(r'^    (?=\w.* descriptor:)',info,flags=re.M)[1:]:
  name=re.search(r'Partition Name:\s+(\w+)',part)
  if name:desc[name[1]]=part
 assert set(desc)=={'boot','dtbo','system','vendor'}
 tmp.mkdir()
 sp.run(['debugfs','-R','rdump / '+str(tmp),str(p.parent/'vendor.img')],check=True)
 files={}
 for f in tmp.rglob('*'):
  if f.is_symlink():files[str(f.relative_to(tmp))]=str(f.readlink())
  elif f.is_file():files[str(f.relative_to(tmp))]=hashlib.sha256(f.read_bytes()).hexdigest()
 assert len(files)>1800
 return desc,files
with tempfile.TemporaryDirectory() as t:
 a,b=inspect('/work/ddv-video',Path(t)/'old')
 c,d=inspect('.',Path(t)/'new')
 assert [k for k in a if a[k]!=c[k]]==['vendor']
 assert b.keys()==d.keys()
 assert {k for k in b if b[k]!=d[k]}=={lib+'/'+mod+'.so' for lib in ['lib','lib64'] for mod in ['libOmxVenc','libOmxVdec','libgrallocutils']}
 print('AVB flags 3. Only vendor descriptor changed.')
 print(len(b),'vendor files and symlinks compared. Only the six expected codec and allocation libraries changed.')
