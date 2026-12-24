import tempfile
import unittest
from pathlib import Path
from check_site import Document, check_reference, internal_file, load_documents

class SiteChecks(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.root = Path(self.folder.name).resolve()
        (self.root / "writing").mkdir()
        (self.root / "writing/index.html").write_text('<h1 id="articles">Writing</h1>')
        (self.root / "index.html").write_text('<a href="/writing/#articles">Writing</a>')
        self.documents = load_documents(self.root)
        self.errors = []
        self.external = set()

    def tearDown(self):
        self.folder.cleanup()

    def check(self, target):
        check_reference(self.root, self.documents, self.root / "index.html", target, self.errors, self.external, hyperlink=True)

    def test_valid_clean_url_and_fragment(self):
        self.check("/writing/#articles")
        self.assertEqual([], self.errors)
        self.assertEqual(self.root / "writing/index.html", internal_file(self.root, "/writing"))

    def test_missing_file_and_fragment(self):
        self.check("/missing/")
        self.check("/writing/#missing")
        self.assertEqual(2, len(self.errors))

    def test_external_is_collected_not_fetched(self):
        self.check("https://example.com/elsewhere#section")
        self.assertEqual({"https://example.com/elsewhere"}, self.external)
        self.assertEqual([], self.errors)

    def test_new_tab_security_and_duplicates(self):
        document = Document()
        document.feed('<a id="a" href="https://example.com" target="_blank">One</a><p id="a">Two</p>')
        self.assertEqual(["https://example.com"], document.blank_without_rel)
        self.assertEqual({"a"}, document.duplicates)

if __name__ == "__main__":
    unittest.main()
