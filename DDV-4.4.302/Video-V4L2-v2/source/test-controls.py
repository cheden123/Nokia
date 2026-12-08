"""Host test of the ioctl sequence extracted from the actual patched encoder."""
from pathlib import Path
import subprocess as sp, tempfile
b=Path('/work/ddv-video2')
s=(b/'source/mm-video-v4l2/vidc/venc/src/video_encoder_device_v4l2.cpp').read_text()
i=s.index('control.id = V4L2_CID_MPEG_VIDC_VIDEO_NUM_P_FRAMES;',s.index('bool venc_dev::venc_set_intra_period('))
body=s[i:s.index('bool venc_dev::venc_set_idr_period(',i)]
assert body.count('DDV VIDC interval')==3
pre=r"""
#include <linux/videodev2.h>
#include <assert.h>
#include <errno.h>
static int calls,fail,logged;
static struct {int num_pframes,num_bframes;} intra_period;
static struct {unsigned codectype;} m_sVenc_cfg;
static struct {int idrperiod;} idrperiod;
static const unsigned ids[]={0x99200a,0x99200b,0x992009};
static int send_control(int fd,unsigned long req,struct v4l2_control *c) {
 assert(fd==7 && req==0xc008561c && calls<3 && c->id==ids[calls]);
 int values[]={intra_period.num_pframes,intra_period.num_bframes,1};
 assert(c->value==values[calls]);
 if (++calls==fail) {errno=EINVAL;return -1;}
 return 0;
}
#define ioctl send_control
#define DEBUG_PRINT_LOW(...) ((void)0)
#define DEBUG_PRINT_ERROR(msg,id,val,err) do {assert((id)==ids[calls-1] && (err)==EINVAL); ++logged;} while(0)
static bool send_period() {
 struct v4l2_control control={};
 int rc=0,m_nDriver_fd=7;
"""
post=r"""
int main() {
 unsigned formats[]={V4L2_PIX_FMT_H264,V4L2_PIX_FMT_HEVC,V4L2_PIX_FMT_VP8};
 for (unsigned fmt:formats) {
  m_sVenc_cfg.codectype=fmt;
  int count=fmt==V4L2_PIX_FMT_VP8 ? 2:3;
  for(int b=0;b<=1;b++) {
   intra_period={29,b};
   for(fail=0;fail<=count;fail++) {
    calls=logged=idrperiod.idrperiod=0;
    assert(send_period()==(fail==0));
    assert(calls==(fail ? fail:count) && logged==(fail!=0));
    assert(idrperiod.idrperiod==(!fail && count==3));
   }
  }
 }
}
"""
with tempfile.TemporaryDirectory() as t:
 exe=t+'/test'
 sp.run(['c++','-std=c++17','-I'+str(b/'include'),'-x','c++','-','-o',exe],input=pre+body+post,text=True,check=True)
 sp.run([exe],check=True)
print('PASS: 22 mock cases for AVC, HEVC and VP8, including every failing ioctl and early return.')
