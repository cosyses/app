import os
import tempfile
import unittest

# A database of its own, not that of .env
directory = tempfile.TemporaryDirectory()
os.environ["DATABASE_URL"] = f"sqlite:///{directory.name}/test.db"

from litestar.testing import TestClient  # noqa: E402

from database import create_tables, engine  # noqa: E402
from main import app  # noqa: E402


class AppTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        create_tables()
        cls.client = cls.enterClassContext(TestClient(app))

    @classmethod
    def tearDownClass(cls):
        engine.dispose()

    def add(self, text, headers=None):
        return self.client.post("/notes", data={"text": text}, headers=headers, follow_redirects=False)

    def test_adds_a_note(self):
        self.assertEqual(self.add("First <note>").status_code, 303)
        self.assertIn("First &lt;note&gt;", self.client.get("/").text)

    def test_refuses_an_empty_note(self):
        self.assertEqual(self.add(" ").status_code, 422)

    def test_refuses_other_sites(self):
        self.assertEqual(self.add("Note", {"Origin": "http://evil.example"}).status_code, 403)


if __name__ == "__main__":
    unittest.main()
