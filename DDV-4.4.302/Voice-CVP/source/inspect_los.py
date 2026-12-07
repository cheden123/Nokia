"""Read kallsyms in one verified, decompressed DDV Image. No device access."""
import argparse
import hashlib
import os
import re
import struct
import subprocess
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('image', type=Path)
parser.add_argument('pattern', nargs='?', default=(
    '^(msm_pcm_routing_(hw_params|process_voice|prepare)|voc_(set_device_config|enable_device)'
    '|voice_(get_cvd_int_version|get_topology|setup_vocproc|send_cvp_(create|media|topology)))'))
parser.add_argument('--dis', action='store_true', help='Disassemble selected functions locally')
args = parser.parse_args()
data = args.image.read_bytes()
if hashlib.sha256(data).hexdigest() != 'ecf41ee7e8872de52515a298d7d3cdf1c7f2a162eb33548d8f899d2bf66ff7e1':
    raise SystemExit('Unexpected Image. Offsets are specific to the DDV 4.4.205 backup.')


def word(offset):
    return struct.unpack_from('<Q', data, offset)[0]


tokens = [data[0x1998a00+i:0x1998e00].split(b'\0', 1)[0]
          for i in struct.unpack_from('<256H', data, 0x1998e00)]
base = word(0x1680300)
pos = 0x17aeb00
symbols = {}
offsets = {}
for n in range(word(0x17aea00)):
    addr = word(0x1680300 + n*8) - base
    size = data[pos]
    name = b''.join(tokens[k] for k in data[pos+1:pos+1+size]).decode()[1:]
    pos += size+1
    symbols[addr] = name
    offsets[name] = addr

assert offsets['_text'] == 0
table = offsets['cvd_version_table_mapping']
versions = [struct.unpack_from('<32sI', data, table+36*i) for i in range(5)]
print('CVD', hex(table), [(s.rstrip(b'\0').decode(), v) for s, v in versions])
addresses = sorted(symbols)
for i, addr in enumerate(addresses):
    name = symbols[addr]
    if not re.search(args.pattern, name):
        continue
    print(hex(addr), name)
    if not args.dis:
        continue
    end = addresses[i+1] if i+1 < len(addresses) else len(data)
    command = [os.environ.get('OBJDUMP', 'aarch64-linux-gnu-objdump'),
               '-D', '-b', 'binary', '-m', 'aarch64', '--start-address='+hex(addr),
               '--stop-address='+hex(end), str(args.image)]
    for line in subprocess.check_output(command, text=True).splitlines():
        branch = re.search(r'\b(?:bl|b)\s+(?:0x)?([0-9a-f]+)', line)
        if branch:
            line += ' ' + symbols.get(int(branch[1], 16), '')
        print(line)
