"""Build private DDV codec objects using the configured Android Ninja graph."""
from pathlib import Path
import subprocess as sp
import shutil

b = Path('/work/ddv-video2')
media = Path('hardware/qcom-caf/msm8998/media')
root = media/'mm-video-v4l2/vidc'
objbase = Path('/work/out-native/soong/.intermediates')
ninja = 'prebuilts/build-tools/linux-x86/bin/ninja'
ar = 'prebuilts/clang/host/linux-x86/clang-r536225/bin/llvm-ar'
sp.run(['bash', b/'headers.sh'], check=True)
# Work on a copy. Keep the Android sources and original archives intact.
copy = b/'source'
shutil.copytree(root/'common',copy/'mm-video-v4l2/vidc/common',dirs_exist_ok=True)
shutil.copytree(root/'venc', copy/'mm-video-v4l2/vidc/venc', dirs_exist_ok=True)
sp.run(['git','apply',b/'encoder.patch'],cwd=copy,check=True)
shutil.copytree(root/'vdec',copy/'mm-video-v4l2/vidc/vdec',dirs_exist_ok=True)
sp.run(['git','apply',b/'video2.patch'],cwd=copy,check=True)
jobs = []
archives = {}
for arch in ['arm','arm64']:
    out = b/arch
    variant = 'android_vendor_'+arch+'_armv8-a_'
    for sub,mod,kind,names in [
        ('common','libOmxVidcCommon','static',['extra_data_handler','vidc_color_converter','vidc_vendor_extensions']),
        ('vdec','libOmxVdec','shared',['frameparser','h264_utils','hevc_utils','mp4_utils','omx_vdec_v4l2','ts_parser']),
        ('venc','libOmxVenc','shared',['omx_video_base','omx_video_encoder','video_encoder_device_v4l2'])]:
        g = root/sub
        p = objbase/g/mod/(variant+kind)
        objects = []
        for name in names:
            obj = Path('obj')/g/'src'/(name+'.o')
            (out/obj.parent).mkdir(parents=True,exist_ok=True)
            jobs.append((p/obj,p,out,'compile'))
            objects.append(out/obj)
        if kind == 'static':
            archives[out] = (p/(mod+'.a'),objects)
        else:
            so = Path('unstripped')/(mod+'.so')
            (out/so.parent).mkdir(exist_ok=True)
            rsp = Path(str(so)+'.rsp')
            old = archives[out][0]
            content = (p/rsp).read_text()
            assert str(old) in content
            content = content.replace(str(p)+'/obj/',str(out)+'/obj/')
            content = content.replace(str(old),str(out/old.name))
            assert all(str(o) in content for o in objects)
            (out/rsp).write_text(content)
            jobs.extend([(p/so,p,out,'link'),(p/so.name,p,out,'strip')])

cache=b/'ninja-commands.local'
cmds = cache.read_text().splitlines() if cache.exists() else sp.check_output([ninja,'-f','/work/out-native/combined-lineage_DDV.ninja',
    '-t','commands','-s',*[job[0] for job in jobs]],text=True).splitlines()
assert len(cmds)==len(jobs)
cache.write_text(chr(10).join(cmds))
for cmd,(_,p,out,stage) in zip(cmds,jobs):
    assert str(p) in cmd
    cmd = cmd.replace(str(p),str(out))
    if stage=='compile':
        assert '-D_TARGET_KERNEL_VERSION_49_' in cmd and ' -c ' in cmd
        sub=p.parent.parent.name
        inc=copy/'mm-video-v4l2/vidc'/sub/'inc'
        cmd=cmd.replace('-D_TARGET_KERNEL_VERSION_49_', '').replace(' -c ',f' -I{b}/include -I{inc} -c ',1)
        cmd=cmd.replace(' '+str(root)+f'/{sub}/src/', ' '+str(copy)+f'/mm-video-v4l2/vidc/{sub}/src/')
    if stage=='link':
        old,objects=archives[out]
        sp.run([ar,'rcs',out/old.name,*objects],check=True)
    sp.run(['bash','-ec',cmd],check=True)
