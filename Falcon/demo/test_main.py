import os
import tempfile
import unittest
from urllib.parse import urlencode

# A database of its own, not that of .env
directory = tempfile.TemporaryDirectory()
os.environ["DATABASE_URL"] = f"sqlite:///{directory.name}/test.db"

from falcon.testing import TestClient  # noqa: E402

from database import create_tables, engine  # noqa: E402
from main import app  # noqa: E402


class AppTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        create_tables()
        cls.client = TestClient(app)

    @classmethod
    def tearDownClass(cls):
        engine.dispose()

    def add(self, text, headers=None):
        form = {"Content-Type": "application/x-www-form-urlencoded"}
        return self.client.simulate_post("/notes", body=urlencode({"text": text}), headers=form | (headers or {}))

    def test_adds_a_note(self):
        self.assertEqual(self.add("First <note>").status_code, 303)
        self.assertIn("First &lt;note&gt;", self.client.simulate_get("/").text)

    def test_refuses_an_empty_note(self):
        self.assertEqual(self.add(" ").status_code, 422)

    def test_refuses_other_sites(self):
        self.assertEqual(self.add("Note", {"Origin": "http://evil.example"}).status_code, 403)


if __name__ == "__main__":
    unittest.main()
