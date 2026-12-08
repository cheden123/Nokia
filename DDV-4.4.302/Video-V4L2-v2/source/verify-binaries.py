"""Check the specific DDV binaries used in the comparison, without distributing them."""
import hashlib,re,struct,subprocess as sp
from pathlib import Path
b=Path('/work/ddv-video2')
objdump='/tmp/evo-ddv/prebuilts/clang/host/linux-x86/clang-r536225/bin/llvm-objdump'
symbol='_ZN8venc_dev21venc_set_intra_periodEjj'
# Image-relative offsets from kallsyms in LineageOS and nm in the v4 build.
for path,off in [('/work/ddv-cvp1/los.Image',0x266c968),
                 ('/work/ddv-cvp4/obj/arch/arm64/boot/Image',0x2256be8)]:
 data=Path(path).read_bytes()
 for i,label in enumerate([b'IDR Period',b'Intra Period for P frames',b'Intra Period for B frames']):
  pos=off+104*i
  assert struct.unpack_from('<I',data,pos)[0]==0x992009+i
  assert data[pos+4:].startswith(label)
 print(Path(path).name,'kernel control table OK')
for name,arm,arm64,low in [('Video-V4L2-v2','arm/libOmxVenc.so','arm64/libOmxVenc.so',10)]:
 def dis(file,*options):
  return sp.check_output([objdump,*options,'-d','--disassemble-symbols='+symbol,b/file],text=True)
 thumb=dis(arm,'--triple=thumbv7-linux-android')
 a64=dis(arm64)
 def matches(text,pattern):
  assert re.search(pattern,text), (name,pattern)
 if low==10:
  for reg,val in [(1,low),(6,low+1)]:
   matches(thumb,rf'movw\s+r{reg}, #0x{0x2000+val:x}\b')
   matches(thumb,rf'movt\s+r{reg}, #0x99\b')
  matches(thumb,r'subs\s+r1, r6, #0x2')
 for val in [low,low+1]:
  reg=re.search(rf'mov\s+(w\d+), #0x{0x2000+val:x}\b',a64)[1]
  matches(a64,rf'movk\s+{reg}, #0x99, lsl #16')
 # The last ioctl loads the IDR control and value together from .rodata.
 # For these ELF files the read-only segment starts at address and offset zero.
 last=a64.rsplit('<ioctl@plt>',1)[0]
 page=int(re.findall(r'adrp\s+x8, (0x[0-9a-f]+)',last)[-1],16)
 disp=int(re.findall(r'ldr\s+d0, \[x8, #(0x[0-9a-f]+)\]',last)[-1],16)
 assert struct.unpack_from('<II',(b/arm64).read_bytes(),page+disp)==(0x992000+low-1,1)
 print(name,'ARM/ARM64 P B IDR',*[hex(0x992000+v) for v in (low,low+1,low-1)])
 for f in (arm,arm64):
  print(hashlib.sha256((b/f).read_bytes()).hexdigest(),f)

symbol='_ZN8omx_vdec20alloc_map_ion_memoryEjjP19ion_allocation_dataP11ion_fd_datai'
for a,opt in [('arm',['--triple=thumbv7-linux-android']),('arm64',[])]:
 enc=(b/a/'libOmxVenc.so').read_bytes()
 dec=(b/a/'libOmxVdec.so').read_bytes()
 assert b'DDV VENC QBUF' in enc and b'DDV VIDC interval' in enc
 assert b'DDV VDEC ION alloc' in dec
 asm=dis(a+'/libOmxVdec.so',*opt)
 assert '#0x2000000' in asm and '#0x4900' in asm
 assert ('#0xc014' if a=='arm' else '#0xc020') in asm
 print(a,'ION system mask 0x02000000 and allocation ioctl verified')
