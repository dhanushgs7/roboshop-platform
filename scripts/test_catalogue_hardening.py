import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

spec=importlib.util.spec_from_file_location("harden_catalogue",Path(__file__).with_name("harden-catalogue.py"))
mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)

class CatalogueHardeningTests(unittest.TestCase):
    def test_expected_dependencies_only(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)/"package.json"
            p.write_text(json.dumps({"dependencies":{"@instana/collector":"^1.132.2","mongodb":"^4.7.0","express":"^4.15.4"},"scripts":{"test":"jest"}}))
            mod.harden(p)
            data=json.loads(p.read_text())
            self.assertEqual(data["dependencies"],{"mongodb":"7.8.0","express":"^4.15.4"})
            self.assertEqual(data["scripts"],{"test":"jest"})

    def test_reject_unreviewed_source(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)/"package.json"
            p.write_text('{"dependencies":{"mongodb":"^6.0.0"}}')
            with self.assertRaises(ValueError):
                mod.harden(p)
