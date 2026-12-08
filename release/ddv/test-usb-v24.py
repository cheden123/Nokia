"""Static checks of DDV init predicates. Does not emulate the USB controller."""
import itertools
from pathlib import Path
import re
import sys

old, new = (Path(p).read_text() for p in sys.argv[1:])
flag = 'vendor.usb.ddv_diag_allowed'
diag = 'diag,serial_cdev,rmnet,adb'
blocks = re.findall(r'^on ([^\n]+)\n((?:[ \t]+[^\n]*\n)*)', new, re.M)
def actions(event, props):
    for expr, body in blocks:
        terms = expr.split(' && ')
        trigger = '' if terms[0].startswith('property:') else terms.pop(0)
        if trigger != event:
            continue
        if all(props.get(k) == v for k, v in
               (t.removeprefix('property:').split('=', 1) for t in terms)):
            yield body

assert new.count('idProduct 0x9091') == old.count('idProduct 0x9091') == 1
first = new.index('# DDV normal boot')
last = new.index('on property:sys.usb.config=' + diag + ' && property:sys.usb.configfs=1 && property:' + flag + '=1')
assert (new[:first] + new[last:]).replace(' && property:' + flag + '=1', '') == old
count = 0
for mode, completed, ready, fs, profile in itertools.product(
        ['unknown','normal','ffbm-02','ffbm-00'], ['0','1'], ['0','1'], ['0','1'],
        [diag,'adb','mtp,adb','mtp','none','diag,serial_cdev,rmnet','rndis,adb']):
    props = {'ro.bootmode':mode, 'sys.boot_completed':completed,
             'sys.usb.ffs.ready':ready, 'sys.usb.configfs':fs, 'sys.usb.config':profile}
    for event in ('early-init',''):
        for body in actions(event,props):
            for value in re.findall(r'setprop vendor\.usb\.ddv_diag_allowed ([01])',body):
                props[flag] = value
    cmds = ''.join(actions('',props))
    selected = profile == diag and fs == '1'
    redirect = selected and mode in ('unknown','normal') and completed == '0'
    assert ('setprop sys.usb.config adb\n' in cmds) == redirect, props
    assert ('idProduct 0x9091' in cmds) == (selected and not redirect and ready == '1'), props
    if redirect:
        assert '/UDC ' not in cmds
        props['sys.usb.config'] = 'adb'
        assert 'idProduct 0x4ee7' in ''.join(actions('',props))
    count += 1
print(count, 'USB predicate cases passed')
