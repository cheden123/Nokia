"""Run from the patched kernel root, or pass that directory as argument."""
from pathlib import Path
import subprocess,sys,tempfile
root=Path(sys.argv[1] if len(sys.argv)>1 else '.')
d=root/'sound/soc/msm/qdsp6v2'
routing=(d/'msm-pcm-routing-v2.c').read_text()
voice=(d/'q6voice.c').read_text()
pcm=(root/'sound/core/pcm_misc.c').read_text()
api=(root/'include/uapi/sound/asound.h').read_text()
def section(s,start,end):
    i=s.index(start)
    return s[i:s.index(end,i)]
assert routing.count('msm_voice_sample_bits(')==4
assert routing.count('msm_voice_sample_bits(bedai->format)')==2
assert 'msm_voice_sample_bits(msm_bedais[reg].format)' in routing
assert voice.index('"invalid_bits"') < voice.index('"cvp_bits"') < voice.index('ret = voice_pack_and_set_cvp_param(v, param_hdr,')
c='''#include <errno.h>
#include <assert.h>
#include <stdio.h>
typedef unsigned short u16;
typedef int snd_pcm_format_t;
#define __force
#define pr_err_ratelimited(...) ((void)0)
'''
c+=section(api,'#define\tSNDRV_PCM_FORMAT_S8','#ifdef SNDRV_LITTLE_ENDIAN')
c+=section(pcm,'struct pcm_format_data {','static struct pcm_format_data pcm_formats')
c+=section(pcm,'static struct pcm_format_data pcm_formats','\n};')+'\n};\n'
c+=section(pcm,'int snd_pcm_format_width(snd_pcm_format_t format)','EXPORT_SYMBOL(snd_pcm_format_width)')
c+=section(routing,'static u16 msm_voice_sample_bits','static int msm_routing_get_bit_width')
c+='''
int main(void) {
    assert(SNDRV_PCM_FORMAT_S16_LE == 2);
    assert(msm_voice_sample_bits(2) == 16);
    assert(msm_voice_sample_bits(SNDRV_PCM_FORMAT_S24_LE) == 24);
    assert(msm_voice_sample_bits(SNDRV_PCM_FORMAT_S24_3LE) == 24);
    assert(msm_voice_sample_bits(SNDRV_PCM_FORMAT_S32_LE) == 0);
    assert(msm_voice_sample_bits(SNDRV_PCM_FORMAT_S8) == 0);
    assert(msm_voice_sample_bits(-1) == 0);
    assert(msm_voice_sample_bits(999) == 0);
    for (int i=0; i<=SNDRV_PCM_FORMAT_LAST; i++) {
        int w=pcm_formats[i].width;
        assert(msm_voice_sample_bits(i)==((w==16 || w==24)?w:0));
    }
    printf("PASS: %d ALSA IDs plus invalid IDs, S16_LE 2 -> 16, both S24 layouts -> 24\\n", SNDRV_PCM_FORMAT_LAST+1);
}
'''
with tempfile.TemporaryDirectory() as tmp:
    exe=Path(tmp)/'test'
    subprocess.run(['cc','-Wall','-Werror','-x','c','-','-o',str(exe)],input=c,text=True,check=True)
    subprocess.run([str(exe)],check=True)
