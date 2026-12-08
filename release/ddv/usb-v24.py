"""DDV only. Change the transient USB composition before binding the UDC."""
from hashlib import sha256
from pathlib import Path
import sys

src, dst = map(Path, sys.argv[1:])
raw = src.read_bytes()
if sha256(raw).hexdigest() != '5460c9f60dd4ab87cf96008b8cc460a2d5654934f53ca0b016f86c2e0064686f':
    raise ValueError('Expected the DDV v2.3 USB rules')
text = raw.decode()
profile = 'property:sys.usb.config=diag,serial_cdev,rmnet,adb && property:sys.usb.configfs=1'
start = 'on ' + profile
bind = 'on property:sys.usb.ffs.ready=1 && ' + profile
gate = ' && property:vendor.usb.ddv_diag_allowed=1'
for trigger in (start, bind):
    if text.count(trigger + '\n') != 1:
        raise ValueError(trigger)
    text = text.replace(trigger + '\n', trigger + gate + '\n')
rules = '''# DDV normal boot reports unknown. Leave factory modes unchanged.
# No persistent property is written. Only redirect a profile already containing adb.
on early-init
    setprop vendor.usb.ddv_diag_allowed 1

on early-init && property:ro.bootmode=unknown
    setprop vendor.usb.ddv_diag_allowed 0

on early-init && property:ro.bootmode=normal
    setprop vendor.usb.ddv_diag_allowed 0

on property:sys.boot_completed=1
    setprop vendor.usb.ddv_diag_allowed 1

''' + start + ''' && property:vendor.usb.ddv_diag_allowed=0
    setprop sys.usb.config adb

'''
text = text.replace(start + gate + '\n', rules + start + gate + '\n')
with dst.open('xb') as out:
    out.write(text.encode())
