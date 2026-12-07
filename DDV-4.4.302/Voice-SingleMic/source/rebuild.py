import os,shlex,shutil,subprocess as sp
from pathlib import Path as P
root=P('/work/ddv-cvp1')
old='/work/out-native/soong/.intermediates/hardware/qcom-caf/msm8998/audio/hal/audio.primary.sdm660'
new=root/'module'
if not new.exists():shutil.copytree(old,new)
for f in new.glob('*/unstripped/*.so.rsp'):
 f.write_text(f.read_text().replace(old,str(new)))
os.chdir('/tmp/evo-ddv')
for l in (root/'commands').read_text().splitlines():
 args=shlex.split(l.replace(old,str(new)))[1:];env=dict(os.environ)
 while '=' in args[0]:
  k,v=args.pop(0).split('=',1);env[k]=v
 assert args[0] in ('prebuilts/clang/host/linux-x86/clang-r536225/bin/clang','prebuilts/clang/host/linux-x86/clang-r536225/bin/clang++','build/soong/scripts/strip.sh'),args[0]
 out=P(args[args.index('-o')+1]);assert out.is_relative_to(new)
 print(args[0],out,flush=True)
 sp.run(args,env=env,check=True)
for arch,lib in [('arm','lib'),('arm64','lib64')]:
 dest=root/'hal'/lib/'hw';dest.mkdir(parents=True,exist_ok=True)
 shutil.copy2(new/('android_vendor_'+arch+'_armv8-a_shared')/'audio.primary.sdm660.so',dest)
