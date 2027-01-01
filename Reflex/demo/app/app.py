import platform
from importlib.metadata import version

import reflex as rx

from database import add_note, database_name, latest_notes


def rows() -> list[dict[str, str]]:
    return [{"text": note.text, "created": f"{note.created:%d %b %Y, %H:%M}"} for note in latest_notes()]


class NotesState(rx.State):
    notes: list[dict[str, str]] = []

    @rx.event
    def load(self):
        self.notes = rows()

    @rx.event
    def add(self, form: dict[str, str]):
        if not add_note(form.get("text", "")):
            return rx.toast.error("A note has 1 to 200 characters.")
        self.notes = rows()


def show_note(note: rx.Var[dict[str, str]]) -> rx.Component:
    return rx.hstack(rx.text(note["text"]), rx.text(note["created"], color_scheme="gray"))


def index() -> rx.Component:
    return rx.container(
        rx.vstack(
            rx.heading("Reflex demo"),
            rx.list.unordered(
                rx.list.item(f"Reflex {version('reflex')}"),
                rx.list.item(f"Python {platform.python_version()}"),
                rx.list.item(f"Database {database_name}"),
            ),
            rx.form(
                rx.hstack(
                    rx.el.label("Note", html_for="text"),
                    rx.input(id="text", name="text", max_length=200, required=True),
                    rx.button("Add", type="submit"),
                    align="center",
                ),
                on_submit=NotesState.add,
                reset_on_submit=True,
            ),
            rx.heading("Notes", size="5"),
            rx.foreach(NotesState.notes, show_note),
            rx.cond(NotesState.notes.length() == 0, rx.text("No notes yet.")),
        ),
    )


app = rx.App(head_components=[rx.el.link(rel="icon", href="/favicon.svg")])
app.add_page(index, title="Reflex demo", on_load=NotesState.load)
