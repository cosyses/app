import os
import tempfile
import unittest

# A database of its own, not that of .env
directory = tempfile.TemporaryDirectory()
os.environ["DATABASE_URL"] = f"sqlite:///{directory.name}/test.db"

from sanic_testing.testing import SanicASGITestClient  # noqa: E402

from database import create_tables, engine  # noqa: E402
from main import app  # noqa: E402


class AppTest(unittest.IsolatedAsyncioTestCase):
    @classmethod
    def setUpClass(cls):
        create_tables()

    @classmethod
    def tearDownClass(cls):
        engine.dispose()

    async def add(self, text, headers=None):
        client = SanicASGITestClient(app)
        _, response = await client.post("/notes", data={"text": text}, headers=headers, follow_redirects=False)
        return response

    async def test_adds_a_note(self):
        self.assertEqual((await self.add("First <note>")).status, 303)
        _, response = await SanicASGITestClient(app).get("/")
        self.assertIn("First &lt;note&gt;", response.text)

    async def test_refuses_an_empty_note(self):
        self.assertEqual((await self.add(" ")).status, 422)

    async def test_refuses_other_sites(self):
        self.assertEqual((await self.add("Note", {"Origin": "http://evil.example"})).status, 403)


if __name__ == "__main__":
    unittest.main()
