"""Compare the actual patched sizing helper against both Venus headers."""
from pathlib import Path
import tempfile,subprocess as sp
b=Path('/work/ddv-video2')
new=Path('/work/out-native/soong/.intermediates/vendor/lineage/build/soong/generated_kernel_includes/gen/usr/include/media/msm_media_info.h')
legacy=b/'include/media/msm_media_info.h'
s=(b/'gr_utils.cpp').read_text()
fn=s[s.index('static unsigned int DdvLinearVideoSize'):s.index('// Returns the final buffer size meant to be allocated with ion')]
assert 'GRALLOC1_CONSUMER_USAGE_VIDEO_ENCODER' in s and 'GRALLOC1_PRODUCER_USAGE_VIDEO_DECODER' in s
with tempfile.TemporaryDirectory() as t:
 p=Path(t)
 for name,h in [('base',new),('kernel',legacy)]:
  (p/(name+'.cpp')).write_text(f'#include <stdint.h>\n#include "{h}"\nunsigned {name}(int w,int h) {{ return VENUS_BUFFER_SIZE(COLOR_FMT_NV12,w,h); }}\n')
 (p/'main.cpp').write_text('#include <stdint.h>\n#include <cassert>\n#include <cstdio>\n'+fn+r"""
unsigned base(int,int),kernel(int,int);
int main(){
 unsigned tests=0;
 for(int w=2;w<=4096;w+=2) for(int h=2;h<=2304;h+=2) {
   unsigned a=base(w,h),k=kernel(w,h);
   assert(DdvLinearVideoSize(a,w,h,true)==(a>k?a:k));
   assert(DdvLinearVideoSize(a,w,h,false)==a);
   ++tests;
 }
 assert(DdvLinearVideoSize(0,1920,1080,true)==0);
 assert(DdvLinearVideoSize(8000000,1920,1080,true)==8000000);
 printf("%u even NV12 geometries checked against kernel and original headers\n",tests);
 for(auto &dim: (const int [][2]){{1280,720},{1920,1080},{3840,2160}}){
   int w=dim[0],h=dim[1];
   printf("%dx%d original=%u kernel=%u v2=%u\n",w,h,base(w,h),kernel(w,h),DdvLinearVideoSize(base(w,h),w,h,true));
 }
}
""")
 sp.run(['g++','-O2','base.cpp','kernel.cpp','main.cpp','-o','test'],cwd=p,check=True)
 sp.run(['./test'],cwd=p,check=True)
