import os
import platform

import nicegui
from nicegui import run, ui

from database import add_note, database_name, latest_notes


# The database is asked in a thread, so other visitors do not wait for it
@ui.refreshable
async def show_notes() -> None:
    notes = await run.io_bound(latest_notes)
    for note in notes:
        with ui.row():
            ui.label(note.text)
            ui.label(f"{note.created:%d %b %Y, %H:%M}").classes("opacity-70")
    if not notes:
        ui.label("No notes yet.")


@ui.page("/")
async def index() -> None:
    async def add() -> None:
        if not await run.io_bound(add_note, text.value or ""):
            ui.notify("A note has 1 to 200 characters.", type="negative")
            return
        text.value = ""
        await show_notes.refresh()

    ui.markdown("# NiceGUI demo")
    ui.markdown(f"- NiceGUI {nicegui.__version__}\n- Python {platform.python_version()}\n- Database {database_name}")
    with ui.row().classes("items-center"):
        text = ui.input("Note").props("maxlength=200").on("keydown.enter", add)
        ui.button("Add", on_click=add)
    ui.markdown("## Notes")
    await show_notes()


# The processes of the reloading server import this file with the second name
if __name__ in {"__main__", "__mp_main__"}:
    ui.run(
        title="NiceGUI demo",
        host="0.0.0.0",
        port=int(os.environ.get("PORT", "8080")),
        reload=os.environ.get("RELOAD") == "yes",
        show=False,
    )
