"""Compile the actual DDV selector with a tiny mock of the voice session."""
from pathlib import Path
import subprocess, sys, tempfile
src = Path(sys.argv[1] if len(sys.argv)>1 else '.')
q = (src/'sound/soc/msm/qdsp6v2/q6voice.c').read_text()
assert q.count('voc_get_tx_rx_topology(v,') == 2
code = q[q.index('static bool ddv_use_default_topology'):q.index('static int voice_send_set_device_cmd(',q.index('static bool ddv_use_default_topology'))]
h = r"""
#include <assert.h>
#include <stdint.h>
#include <stdbool.h>
typedef uint32_t u32;
enum { VOICEMMODE1_VSID=0x11c05000, AFE_PORT_ID_INT0_MI2S_RX=4142,
 AFE_PORT_ID_INT3_MI2S_TX=4149, CVD_INT_VERSION_2_3=4, VOICE_LCH_START=1,
 CVP_VOC_RX_TOPOLOGY_CAL=0,CVP_VOC_TX_TOPOLOGY_CAL=1,
 VSS_IVOCPROC_TOPOLOGY_ID_NONE=0x10f70,
 VSS_IVOCPROC_TOPOLOGY_ID_RX_DEFAULT=0x10f77,
 VSS_IVOCPROC_TOPOLOGY_ID_TX_SM_ECNS=0x10f71 };
struct endpoint {int port_id,no_of_channels,sample_rate,bits_per_sample;};
struct voice_data {u32 session_id; struct endpoint dev_rx,dev_tx; int lch_mode,disable_topology;};
static struct {int ec_ref_ext,cvd_version;} common={0,4};
static u32 ids[]={0x10f8b,0x10f89};
#define voice_get_topology(i) ids[i]
#define voice_get_cvd_int_version(i) (i)
#define pr_debug(...) ((void)0)
#define ddv_voice_event(...) ((void)0)
"""
t = r"""
static struct voice_data v={0x11c05000,{4142,1,48000,16},{4149,1,48000,16},0,0};
static void check(u32 rx,u32 tx) {
 u32 a,b;
 voc_get_tx_rx_topology(&v,&b,&a);
 assert(a==rx && b==tx);
}
#define MISS(x) do { (x)++; check(ids[0],ids[1]); (x)--; } while(0)
int main(void) {
 check(0x10f77,0x10f71);
 MISS(v.session_id); MISS(common.ec_ref_ext); MISS(common.cvd_version);
 MISS(v.dev_rx.port_id); MISS(v.dev_tx.port_id);
 MISS(v.dev_rx.no_of_channels); MISS(v.dev_tx.no_of_channels);
 MISS(v.dev_rx.sample_rate); MISS(v.dev_tx.sample_rate);
 MISS(v.dev_rx.bits_per_sample); MISS(v.dev_tx.bits_per_sample);
 MISS(ids[0]); MISS(ids[1]);
 v.lch_mode=1; check(0x10f70,0x10f70); v.lch_mode=0;
 v.disable_topology=1; check(0x10f70,0x10f70); v.disable_topology=0;
 check(0x10f77,0x10f71);
}
"""
with tempfile.TemporaryDirectory() as tmp:
    exe = str(Path(tmp)/'route')
    subprocess.run(['cc','-Wall','-Werror','-x','c','-','-o',exe],input=h+code+t,text=True,check=True)
    subprocess.run([exe],check=True)
print('17 selector cases passed (mock session, no DSP)')
