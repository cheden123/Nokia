"""Reconstruct DDV images locally. No USB access or flashing."""
import argparse
import hashlib
import shutil
import subprocess
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent


def hashes(name):
    lines = (HERE / (name + ".sha256")).read_text().splitlines()
    return {filename: digest for digest, filename in map(str.split, lines)}


def verify(path, expected):
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(2**20), b""):
            digest.update(block)
    if digest.hexdigest() != expected:
        raise ValueError(f"SHA-256 mismatch for {path}")


def restore(variant, base, patches, output):
    if output.exists():
        raise FileExistsError(output)
    if variant in ("Width", "CVP"):
        original = hashes("SingleMic")
        verify(base / "vendor.img", original["vendor.img"])
        deltas = hashes(variant + "-patches")
    else:
        original = hashes("BASE")
        deltas = hashes("PATCHES")
    target = hashes(variant)
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as temp:
        result = Path(temp) / "images"
        result.mkdir()
        for filename, expected in target.items():
            source = base / filename
            verify(source, original[filename])
            dest = result / filename
            if expected == original[filename]:
                shutil.copyfile(source, dest)
            else:
                delta = patches / f"{variant}-{source.stem}.zst"
                verify(delta, deltas[delta.name])
                subprocess.run(["zstd", "-q", "-d", "--long=30",
                                f"--patch-from={source.resolve()}", str(delta.resolve()),
                                "-o", str(dest.resolve())], check=True)
            verify(dest, expected)
            print(filename, "OK", flush=True)
        shutil.copyfile(HERE / (variant + ".sha256"), result / "SHA256SUMS")
        result.rename(output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("variant", choices=["CVP", "Width", "SingleMic", "Diagnostic", "Primary"])
    for arg in ("base", "patches", "output"):
        parser.add_argument(arg, type=Path)
    args = parser.parse_args()
    restore(**vars(args))
