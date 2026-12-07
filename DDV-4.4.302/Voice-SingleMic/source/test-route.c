#include <assert.h>
#include <stdio.h>
#include <string.h>
#include <stdbool.h>
#define PROPERTY_VALUE_MAX 92
#define DMIC_FLAG 4
#define ALOGI(...) ((void)0)
enum {AUDIO_MODE_IN_CALL=2,AUDIO_DEVICE_OUT_EARPIECE=1,AUDIO_DEVICE_OUT_SPEAKER=2,AUDIO_DEVICE_OUT_SPEAKER_SAFE=4,SND_DEVICE_IN_VOICE_DMIC=41,SND_DEVICE_IN_VOICE_SPEAKER_DMIC=43,SND_DEVICE_IN_HANDSET_MIC=4,SND_DEVICE_IN_VOICE_SPEAKER_MIC=11};
static bool hfp,ddv;
#define audio_extn_hfp_is_active(a) hfp
#define property_get(k,v,d) strcpy(v,ddv?"DDV":"other")
static int route(int mode,int out_device,int snd_device,unsigned *flags){
 struct state { unsigned acdb_settings; } s={*flags},*adev=&s;
#include "route.c"
 *flags=s.acdb_settings;
 return snd_device;
}
int main(void){
 int count=0;
 for(int m=0;m<4;m++)for(int out=0;out<9;out++)for(int in=0;in<60;in++)for(int h=0;h<2;h++)for(int d=0;d<2;d++){
  ddv=d;hfp=h;unsigned flags=0xff;
  int expected=in;
  if(d&&!h&&m==2){if(out==1&&in==41)expected=4;if((out==2||out==4)&&in==43)expected=11;}
  assert(route(m,out,in,&flags)==expected);
  assert(flags==(in==expected?0xff:0xfb));count++;
 }
 printf("%d mocked route cases passed\n",count);
}
