import importlib.util
from pathlib import Path
import unittest
spec=importlib.util.spec_from_file_location("resolve_import",Path(__file__).with_name("resolve-import-image.py"))
mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
class ImportTests(unittest.TestCase):
    def test_user_uses_user_image(self): self.assertIn("/user:",mod.resolve("user"))
    def test_catalogue_and_user_distinct(self): self.assertNotEqual(mod.resolve("catalogue"),mod.resolve("user"))
    def test_publish_requires_digest(self):
        with self.assertRaises(ValueError):mod.resolve("catalogue",publish=True)
    def test_digest_mapping(self):
        self.assertEqual(mod.resolve("catalogue","sha256:"+"a"*64,True),"joindevops/catalogue@sha256:"+"a"*64)
    def test_reject_local_dispatch(self):
        with self.assertRaises(ValueError):mod.resolve("dispatch")
    def test_reject_local_shipping(self):
        with self.assertRaises(ValueError):mod.resolve("shipping")
    def test_reject_arbitrary_service(self):
        with self.assertRaises(ValueError):mod.resolve("../../password")
if __name__=="__main__":unittest.main()
