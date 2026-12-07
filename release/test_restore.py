"""Exercise both release formats with small synthetic images and real zstd."""
import hashlib
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import restore


class RestoreTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        override = patch.object(restore, "HERE", self.root)
        override.start()
        self.addCleanup(override.stop)
        self.base = self.root / "base"
        self.base.mkdir()
        for name in ("boot.img", "vendor.img", "vbmeta.img"):
            (self.base / name).write_bytes(name.encode() * 2048)
        self.manifest("BASE", self.base.glob("*.img"))
        self.manifest("SingleMic", self.base.glob("*.img"))
        self.output = self.root / "result"

    def manifest(self, name, paths):
        lines = [f"{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n"
                 for p in paths]
        (self.root / (name + ".sha256")).write_text("".join(lines))

    def prepare(self, variant):
        target = self.root / "target"
        target.mkdir()
        for name in ("boot.img", "vbmeta.img"):
            source = self.base / name
            dest = target / name
            dest.write_bytes(source.read_bytes() + b"changed")
            delta = self.root / f"{variant}-{source.stem}.zst"
            subprocess.run(["zstd", "-q", f"--patch-from={source}",
                            str(dest), "-o", str(delta)], check=True)
        if variant not in ("Width", "CVP"):
            (target / "vendor.img").write_bytes((self.base / "vendor.img").read_bytes())
        self.manifest(variant, target.glob("*.img"))
        self.manifest(variant + "-patches" if variant in ("Width", "CVP") else "PATCHES",
                      self.root.glob("*.zst"))
        return target

    def test_cvp_pair_and_vendor_guard(self):
        target = self.prepare("CVP")
        vendor = self.base / "vendor.img"
        original = vendor.read_bytes()
        vendor.write_bytes(b"wrong")
        with self.assertRaisesRegex(ValueError, "vendor.img"):
            restore.restore("CVP", self.base, self.root, self.output)
        self.assertFalse(self.output.exists())
        vendor.write_bytes(original)
        restore.restore("CVP", self.base, self.root, self.output)
        self.assertEqual(original, vendor.read_bytes())
        self.assertFalse((self.output / "vendor.img").exists())
        for p in target.glob("*.img"):
            self.assertEqual(p.read_bytes(), (self.output / p.name).read_bytes())

    def test_width_preserves_vendor(self):
        target = self.prepare("Width")
        original = (self.base / "vendor.img").read_bytes()
        restore.restore("Width", self.base, self.root, self.output)
        self.assertEqual(original, (self.base / "vendor.img").read_bytes())
        self.assertFalse((self.output / "vendor.img").exists())
        for p in target.glob("*.img"):
            self.assertEqual(p.read_bytes(), (self.output / p.name).read_bytes())
        with self.assertRaises(FileExistsError):
            restore.restore("Width", self.base, self.root, self.output)

    def test_wrong_vendor(self):
        self.prepare("Width")
        (self.base / "vendor.img").write_bytes(b"wrong")
        with self.assertRaisesRegex(ValueError, "vendor.img"):
            restore.restore("Width", self.base, self.root, self.output)
        self.assertFalse(self.output.exists())

    def test_corrupt_delta(self):
        self.prepare("Width")
        (self.root / "Width-vbmeta.zst").write_bytes(b"bad")
        with self.assertRaisesRegex(ValueError, "Width-vbmeta"):
            restore.restore("Width", self.base, self.root, self.output)
        self.assertFalse(self.output.exists())

    def test_legacy_three_images(self):
        target = self.prepare("Diagnostic")
        restore.restore("Diagnostic", self.base, self.root, self.output)
        for p in target.glob("*.img"):
            self.assertEqual(p.read_bytes(), (self.output / p.name).read_bytes())


if __name__ == "__main__":
    unittest.main()
