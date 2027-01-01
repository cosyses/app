from importlib.metadata import version

import reflex as rx


def index() -> rx.Component:
    return rx.container(rx.heading("Reflex"), rx.text(f"Reflex {version('reflex')}"))


app = rx.App(head_components=[rx.el.link(rel="icon", href="/favicon.svg")])
app.add_page(index, title="Reflex")
