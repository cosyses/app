import os
import tempfile
import unittest

# A database of its own, not that of .env
directory = tempfile.TemporaryDirectory()
os.environ["DATABASE_URL"] = f"sqlite:///{directory.name}/test.db"

from app.app import rows  # noqa: E402
from database import add_note, create_tables, engine  # noqa: E402


class AppTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        create_tables()

    @classmethod
    def tearDownClass(cls):
        engine.dispose()

    def test_shows_a_new_note(self):
        self.assertTrue(add_note("First <note>"))
        self.assertEqual(rows()[0]["text"], "First <note>")

    def test_refuses_an_empty_note(self):
        self.assertFalse(add_note(" "))


if __name__ == "__main__":
    unittest.main()
