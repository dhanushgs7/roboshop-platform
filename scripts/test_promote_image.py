"""Offline regression tests for digest promotion and environment order."""
import importlib.util
import shutil
import tempfile
import unittest
from pathlib import Path
import yaml

SPEC = importlib.util.spec_from_file_location("promote_image", Path(__file__).with_name("promote-image.py"))
mod = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(mod)
DIGEST = "sha256:" + "a" * 64
IMAGE = "123456789012.dkr.ecr.us-east-1.amazonaws.com/roboshop/catalogue"


class PromoteImageTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.original_root = mod.ROOT
        self.addCleanup(setattr, mod, "ROOT", self.original_root)
        mod.ROOT = Path(self.temp.name)
        shutil.copytree(self.original_root / "k8s", mod.ROOT / "k8s")

    def test_dev_digest_and_next_environment(self):
        mod.promote("dev", "catalogue", IMAGE, DIGEST)
        mod.promote("sit", "catalogue", source="dev")
        cfg = yaml.safe_load(mod.path("sit").read_text())
        self.assertEqual(cfg["images"][0]["digest"], DIGEST)
        self.assertEqual(cfg["images"][0]["newName"], IMAGE)

    def test_reject_skip_environment(self):
        mod.promote("dev", "catalogue", IMAGE, DIGEST)
        with self.assertRaises(ValueError):
            mod.promote("prod", "catalogue", source="dev")

    def test_reject_mutable_tag(self):
        with self.assertRaises(ValueError):
            mod.promote("dev", "catalogue", IMAGE, "latest")

    def test_reject_wrong_service_repository(self):
        with self.assertRaises(ValueError):
            mod.promote("dev", "catalogue", IMAGE.replace("catalogue", "payment"), DIGEST)

    def test_reject_direct_prod(self):
        with self.assertRaises(ValueError):
            mod.promote("prod", "catalogue", IMAGE, DIGEST)


if __name__ == "__main__":
    unittest.main()
