"""An original compressed duplicate must prove every new decoder stream byte."""
from copy import deepcopy
import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT.parent / "Magic Power"
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(SOURCE / "tools"))
from crossgate_pet_source_streams import apply_source_stream_extensions, MANIFEST


@unittest.skipUnless((SOURCE / "tools/cg_assets.py").exists(), "Original client source required")
class OriginalStreamRecoveryTest(unittest.TestCase):
    def setUp(self):
        import cg_assets
        self.cg = cg_assets
        self.previous = dict(self.cg.resource_streams())
        self.original_file = self.cg.DATA / "resource-streams.json"
        self.source_hash = hashlib.sha256(self.original_file.read_bytes()).hexdigest()
        self.base = bytes.fromhex(json.loads(self.original_file.read_text())["db03"])
        self.cg.resource_streams()["db03"] = self.base
        self.cg.graphic_data.cache_clear()

    def tearDown(self):
        self.cg.resource_streams().clear()
        self.cg.resource_streams().update(self.previous)
        self.cg.graphic_data.cache_clear()
        self.assertEqual(hashlib.sha256(self.original_file.read_bytes()).hexdigest(), self.source_hash)

    def test_intact_original_duplicate_recovers_exact_pixels_and_palette(self):
        with self.assertRaisesRegex(ValueError, "artwork key"):
            self.cg.graphic_data("puk3", 391529)
        report = apply_source_stream_extensions(self.cg)
        self.assertFalse(report[0]["already_applied"])
        self.assertEqual(self.cg.graphic_data("puk3", 391529), self.cg.graphic_data("puk3", 276527))
        extended = self.cg.resource_streams()["db03"]
        self.assertEqual(extended[:len(self.base)], self.base)
        self.assertTrue(apply_source_stream_extensions(self.cg)[0]["already_applied"])
        self.assertEqual(self.cg.resource_streams()["db03"], extended)

    def test_changed_source_or_unproved_extension_fails_before_cache_mutation(self):
        source = json.loads(MANIFEST.read_text())
        for field in ("extension", "payload"):
            invalid = deepcopy(source)
            entry = invalid["extensions"][0]
            if field == "extension":
                tail = bytearray.fromhex(entry["extension_hex"])
                tail[-1] ^= 1
                entry["extension_hex"] = tail.hex()
            else:
                entry["encrypted"]["raw_sha256"] = "0" * 64
            with tempfile.TemporaryDirectory(prefix="crossgate-source-stream-") as directory:
                path = Path(directory) / "invalid.json"
                path.write_text(json.dumps(invalid))
                with self.assertRaises(ValueError):apply_source_stream_extensions(self.cg, path)
            self.assertEqual(self.cg.resource_streams()["db03"], self.base)


if __name__ == "__main__":unittest.main()
