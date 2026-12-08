"""Compare all replaced DDV library labels with the bootable v1 image."""
import subprocess
import sys
import tempfile
from pathlib import Path

def label(image, name):
    with tempfile.TemporaryDirectory() as folder:
        target = Path(folder) / "label"
        subprocess.run(["debugfs", "-R", f"ea_get -f {target} {name} security.selinux",
                        image], check=True, stderr=subprocess.PIPE)
        return target.read_bytes()

if len(sys.argv) != 3:
    raise SystemExit("usage: check-labels.py reference.img candidate.img")
errors = []
for lib in ("lib", "lib64"):
    for module in ("libgrallocutils", "libOmxVdec", "libOmxVenc"):
        name = f"/{lib}/{module}.so"
        expected = label(sys.argv[1], name)
        actual = label(sys.argv[2], name)
        kind = "same_process_hal_file" if module == "libgrallocutils" else "vendor_file"
        if expected != f"u:object_r:{kind}:s0\0".encode() or actual != expected:
            errors.append(f"{name} reference={expected!r} candidate={actual!r}")
        else:
            print(name, kind, "OK")
if errors:
    raise SystemExit("\n".join(errors))
