"""Host tests for the DDV fallback. Pass the patched display tree."""
from pathlib import Path
import sys, subprocess, tempfile
s=(Path(sys.argv[1])/'gralloc/gr_ion_alloc.cpp').read_text()
code=s[s.index('struct DdvIonFlush'):s.index('\n#else',s.index('struct DdvIonFlush'))]
pre=r'''
#include <cassert>
#include <cerrno>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <linux/dma-buf.h>
#define ATRACE_CALL()
#define ATRACE_INT(a,b)
#define ALOGE(...) ((void)0)
#define INT(x) int(x)
enum {CACHE_CLEAN=1,CACHE_INVALIDATE=2};
class IonAlloc { public: int ion_dev_fd_=11; int CleanBuffer(void*,unsigned,unsigned,int,int,int); };
static int mock(int,int,void*);
#define ioctl mock
'''
post=r'''
static int error, legacyError, calls, op;
static char buf[4096];
static int mock(int fd,int cmd,void *arg) {
 ++calls;
 if (fd==22) {
   assert(cmd==int(DMA_BUF_IOCTL_SYNC));
   errno=error;
   return error ? -1 : 0;
 }
 assert(fd==11 && unsigned(cmd)==0xc0104906U);
 auto *c=static_cast<DdvIonCustom*>(arg);
 assert(c->cmd==(op==CACHE_CLEAN ? 0xc0184d00U : 0xc0184d01U));
 auto *f=reinterpret_cast<DdvIonFlush*>(c->arg);
 assert(!f->handle && f->fd==22 && f->vaddr==buf && f->offset==0 && f->length==sizeof(buf));
 errno=legacyError;
 return legacyError ? -1 : 0;
}
int main() {
 IonAlloc a;
 for(op=1;op<=2;op++){
   auto run=[&](){calls=0;return a.CleanBuffer(buf,sizeof(buf),0,999,op,22);};
   error=legacyError=0;assert(run()==0 && calls==1);
   error=EACCES;assert(run()==-EACCES && calls==1);
   error=ENOTTY;assert(run()==0 && calls==2);
   legacyError=EINVAL;assert(run()==-EINVAL && calls==2);
 }
 assert(DdvSyncIon(11,22,nullptr,1,0,1)==-EINVAL);
 assert(a.CleanBuffer(buf,1,0,0,99,22)<0);
}
'''
with tempfile.TemporaryDirectory() as d:
 exe=d+'/test'
 subprocess.run(['c++','-std=c++17','-Wall','-Werror','-x','c++','-','-o',exe],input=pre+code+post,text=True,check=True)
 subprocess.run([exe],check=True)
print('PASS: native sync, ENOTTY fallback, both ION commands, fd import, invalid inputs and errors (mock ioctl, 64-bit)')
