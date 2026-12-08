"""Create a local DDV Fastboot ZIP and verify every archived byte."""
from pathlib import Path
import hashlib, sys, zipfile

src, manifest, dest = map(Path, sys.argv[1:4])
here = Path(__file__).resolve().parent
version = sys.argv[4]
expected = {name: digest for digest, name in
            (line.split() for line in manifest.read_text().splitlines())}
assert set(expected) == {s+'.img' for s in ('boot','dtbo','system','vendor','vbmeta')}
extra = {'VERSION.txt':(version+'\n').encode('utf-8-sig'),
         'SHA256SUMS':manifest.read_bytes(),
         'README-RU.txt':(here/'README-RU.txt').read_text(encoding='utf8').encode('utf-8-sig'),
         'Install-DDV.ps1':(here/'Install-DDV.ps1').read_bytes()}
tmp = dest.with_suffix('.partial')
assert not dest.exists()
with zipfile.ZipFile(tmp,'x',zipfile.ZIP_DEFLATED,compresslevel=2) as z:
    for name in expected:
        z.write(src/name,name)
    for name,data in extra.items():
        z.writestr(name,data)
def digest(stream):
    h=hashlib.sha256()
    for block in iter(lambda:stream.read(4<<20),b''):
        h.update(block)
    return h.hexdigest()
with zipfile.ZipFile(tmp) as z:
    assert set(z.namelist()) == set(expected)|set(extra)
    for name,h in expected.items():
        with z.open(name) as stream:
            assert digest(stream)==h, name
    for name,data in extra.items():
        assert z.read(name)==data
with tmp.open('rb') as stream:
    h=digest(stream)
tmp.rename(dest)
dest.with_suffix('.zip.sha256').write_text(h+'  '+dest.name+'\n',encoding='ascii')
print(dest, dest.stat().st_size, h)
