import os
import tempfile
import unittest

# A database of its own, not that of .env
directory = tempfile.TemporaryDirectory()
os.environ["DATABASE_URL"] = f"sqlite:///{directory.name}/test.db"

from aiohttp import web  # noqa: E402
from aiohttp.test_utils import AioHTTPTestCase  # noqa: E402

from database import create_tables, engine  # noqa: E402
from main import routes  # noqa: E402


class AppTest(AioHTTPTestCase):
    @classmethod
    def setUpClass(cls):
        create_tables()

    @classmethod
    def tearDownClass(cls):
        engine.dispose()

    # An application belongs to the event loop of one test
    async def get_application(self):
        app = web.Application()
        app.add_routes(routes)
        return app

    async def add(self, text, headers=None):
        return await self.client.post("/notes", data={"text": text}, headers=headers, allow_redirects=False)

    async def test_adds_a_note(self):
        self.assertEqual((await self.add("First <note>")).status, 303)
        self.assertIn("First &lt;note&gt;", await (await self.client.get("/")).text())

    async def test_refuses_an_empty_note(self):
        self.assertEqual((await self.add(" ")).status, 422)

    async def test_refuses_other_sites(self):
        self.assertEqual((await self.add("Note", {"Origin": "http://evil.example"})).status, 403)


if __name__ == "__main__":
    unittest.main()
