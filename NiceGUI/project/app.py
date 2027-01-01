import os

import nicegui
from nicegui import ui


@ui.page("/")
def index() -> None:
    ui.markdown(f"# NiceGUI\nNiceGUI {nicegui.__version__}")


# The processes of the reloading server import this file with the second name
if __name__ in {"__main__", "__mp_main__"}:
    ui.run(
        title="NiceGUI",
        host="0.0.0.0",
        port=int(os.environ.get("PORT", "8080")),
        reload=os.environ.get("RELOAD") == "yes",
        show=False,
    )
