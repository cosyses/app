import os
import tempfile
import unittest

# A database of its own, not that of .env
directory = tempfile.TemporaryDirectory()
os.environ["DATABASE_URL"] = f"sqlite:///{directory.name}/test.db"

from fastapi.testclient import TestClient  # noqa: E402

from database import create_tables, engine  # noqa: E402
from main import app  # noqa: E402


class AppTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        create_tables()
        cls.client = TestClient(app, follow_redirects=False)

    @classmethod
    def tearDownClass(cls):
        engine.dispose()

    def test_adds_a_note(self):
        self.assertEqual(self.client.post("/notes", data={"text": "First <note>"}).status_code, 303)
        self.assertIn("First &lt;note&gt;", self.client.get("/").text)
        self.assertEqual(self.client.get("/api/notes").json()[0]["text"], "First <note>")

    def test_refuses_an_empty_note(self):
        self.assertEqual(self.client.post("/notes", data={"text": " "}).status_code, 422)

    def test_refuses_other_sites(self):
        response = self.client.post("/notes", data={"text": "Note"}, headers={"Origin": "http://evil.example"})
        self.assertEqual(response.status_code, 403)


if __name__ == "__main__":
    unittest.main()
