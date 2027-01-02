from importlib.metadata import version

import pynecone as pc


class State(pc.State):
    pass


def index() -> pc.Component:
    return pc.container(pc.heading("Reflex"), pc.text(f"Reflex {version('pynecone')}"))


app = pc.App(state=State)
app.add_page(index, title="Reflex", image="/favicon.svg")
app.compile()
