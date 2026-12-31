import os
import tempfile
import unittest

# A database of its own, not that of .env
directory = tempfile.TemporaryDirectory()
os.environ["DATABASE_URL"] = f"sqlite:///{directory.name}/test.db"

import gradio as gr  # noqa: E402

from app import add  # noqa: E402
from database import create_tables, engine  # noqa: E402


class DemoTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        create_tables()

    @classmethod
    def tearDownClass(cls):
        engine.dispose()

    def test_adds_a_note(self):
        text, rows = add("First <note>")
        self.assertEqual(text, "")
        self.assertEqual(rows[0][0], "First <note>")

    def test_refuses_an_empty_note(self):
        with self.assertRaises(gr.Error):
            add(" ")


if __name__ == "__main__":
    unittest.main()
