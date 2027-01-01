import os
import tempfile

import pytest
from nicegui import ui
from nicegui.testing import User

# A database of its own, not that of .env
directory = tempfile.TemporaryDirectory()
os.environ["DATABASE_URL"] = f"sqlite:///{directory.name}/test.db"

import app  # noqa: E402
from database import create_tables, engine  # noqa: E402


@pytest.fixture(scope="module", autouse=True)
def tables():
    create_tables()
    yield
    engine.dispose()


@pytest.mark.module_under_test(app)
async def test_adds_a_note(user: User) -> None:
    await user.open("/")
    user.find(kind=ui.input).type("First <note>")
    user.find(kind=ui.button).click()
    await user.should_see("First <note>", retries=20)


@pytest.mark.module_under_test(app)
async def test_refuses_an_empty_note(user: User) -> None:
    await user.open("/")
    user.find(kind=ui.button).click()
    await user.should_see("A note has 1 to 200 characters.", retries=20)
