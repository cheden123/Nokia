"""Point HMI.id at the existing fingerprint suffix in this exact DDV ELF."""
import hashlib
import struct
import sys
from pathlib import Path

src, dst = map(Path, sys.argv[1:])
data = src.read_bytes()
if hashlib.sha256(data).hexdigest() != 'f482d24e1cba2d886ae3ac1886585d7ec41aa77c82f3901aa309d46f044b5d94':
    raise ValueError('Unexpected DDV library')
# HMI at 0x3d1b8, id at +8. First PT_LOAD maps file offsets directly.
entry = struct.pack('<QQq', 0x3d1c0, 1027, 0x22370)
if data.count(entry) != 1 or not data.startswith(b'cdfinger.fingerprint\0', 0x22370):
    raise ValueError('Unexpected HMI relocation')
offset = data.index(entry) + 16
fixed = data[:offset] + struct.pack('<q', 0x22379) + data[offset+8:]
if not fixed.startswith(b'fingerprint\0', struct.unpack_from('<q', fixed, offset)[0]):
    raise ValueError('Invalid module ID')
with dst.open('xb') as out:
    out.write(fixed)
