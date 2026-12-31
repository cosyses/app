import os
import tempfile
import unittest

# A database of its own, not that of .env
directory = tempfile.TemporaryDirectory()
os.environ["DATABASE_URL"] = f"sqlite:///{directory.name}/test.db"

from dash import no_update  # noqa: E402

from database import create_tables, engine  # noqa: E402

# Dash reads the layout, and with it the notes, as soon as the application is imported
create_tables()

from app import add, server  # noqa: E402


class DemoTest(unittest.TestCase):
    @classmethod
    def tearDownClass(cls):
        engine.dispose()

    def test_adds_a_note(self):
        _, text, message = add(1, "First <note>")
        self.assertEqual((text, message), ("", ""))
        self.assertIn("First <note>", server.test_client().get("/_dash-layout").json["props"]["children"][-1]["props"]["children"][0]["props"]["children"])

    def test_refuses_an_empty_note(self):
        notes, _, message = add(1, " ")
        self.assertIs(notes, no_update)
        self.assertTrue(message)


if __name__ == "__main__":
    unittest.main()
