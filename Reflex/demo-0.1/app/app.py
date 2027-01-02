import platform
from importlib.metadata import version

import pynecone as pc

from database import add_note, database_name, latest_notes


def rows() -> list[dict[str, str]]:
    return [{"text": note.text, "created": f"{note.created:%d %b %Y, %H:%M}"} for note in latest_notes()]


class NotesState(pc.State):
    notes: list[dict[str, str]] = []
    text: str = ""
    message: str = ""

    def load(self):
        self.notes = rows()

    def add(self):
        if not add_note(self.text):
            self.message = "A note has 1 to 200 characters."
            return
        self.text = ""
        self.message = ""
        self.notes = rows()


def show_note(note) -> pc.Component:
    return pc.hstack(pc.text(note["text"]), pc.text(note["created"], opacity="0.7"))


def index() -> pc.Component:
    return pc.container(
        pc.vstack(
            pc.heading("Reflex demo"),
            pc.unordered_list(
                pc.list_item(f"Reflex {version('pynecone')}"),
                pc.list_item(f"Python {platform.python_version()}"),
                pc.list_item(f"Database {database_name}"),
            ),
            pc.hstack(
                pc.form_label("Note", html_for="text"),
                pc.input(id="text", value=NotesState.text, on_change=NotesState.set_text, max_length=200),
                pc.button("Add", on_click=NotesState.add),
            ),
            pc.text(NotesState.message),
            pc.heading("Notes", size="md"),
            pc.foreach(NotesState.notes, show_note),
            align_items="start",
            spacing="1em",
        ),
        padding_top="3em",
    )


app = pc.App(state=NotesState)
app.add_page(index, title="Reflex demo", image="/favicon.svg", on_load=NotesState.load)
app.compile()
