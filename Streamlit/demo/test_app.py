import os
import tempfile
import unittest

# A database of its own, not that of .env
directory = tempfile.TemporaryDirectory()
os.environ["DATABASE_URL"] = f"sqlite:///{directory.name}/test.db"

from streamlit.testing.v1 import AppTest  # noqa: E402

from database import create_tables, engine  # noqa: E402


class DemoTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        create_tables()

    @classmethod
    def tearDownClass(cls):
        engine.dispose()

    def add(self, text):
        app = AppTest.from_file("app.py", default_timeout=30).run()
        app.text_input[0].input(text)
        app.button[0].click().run()
        self.assertFalse(app.exception)
        return app

    def test_adds_a_note(self):
        self.assertIn("First <note>", [element.value for element in self.add("First <note>").text])

    def test_refuses_an_empty_note(self):
        self.assertEqual(len(self.add(" ").error), 1)


if __name__ == "__main__":
    unittest.main()
