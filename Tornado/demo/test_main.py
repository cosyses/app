import os
import tempfile
import unittest
from urllib.parse import urlencode

# A database of its own, not that of .env
directory = tempfile.TemporaryDirectory()
os.environ["DATABASE_URL"] = f"sqlite:///{directory.name}/test.db"

from tornado.testing import AsyncHTTPTestCase  # noqa: E402

from database import create_tables, engine  # noqa: E402
from main import create_app  # noqa: E402


class AppTest(AsyncHTTPTestCase):
    @classmethod
    def setUpClass(cls):
        create_tables()

    @classmethod
    def tearDownClass(cls):
        engine.dispose()

    def get_app(self):
        return create_app()

    def add(self, text, headers=None):
        body = urlencode({"text": text})
        return self.fetch("/notes", method="POST", body=body, headers=headers, follow_redirects=False)

    def test_adds_a_note(self):
        self.assertEqual(self.add("First <note>").code, 303)
        self.assertIn("First &lt;note&gt;", self.fetch("/").body.decode())

    def test_refuses_an_empty_note(self):
        self.assertEqual(self.add(" ").code, 422)

    def test_refuses_other_sites(self):
        self.assertEqual(self.add("Note", {"Origin": "http://evil.example"}).code, 403)


if __name__ == "__main__":
    unittest.main()
