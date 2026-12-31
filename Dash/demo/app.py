import platform
from importlib.metadata import version

from dash import Dash, Input, Output, State, callback, dcc, html, no_update

from database import add_note, database_name, latest_notes

app = Dash(__name__, title="Dash demo")
server = app.server


def note_items() -> list[html.Li]:
    items = [html.Li([note.text, " ", html.Small(f"{note.created:%d %b %Y, %H:%M}")]) for note in latest_notes()]
    return items or [html.Li("No notes yet.")]


# A function, so that every visit reads the notes again
def layout() -> html.Main:
    return html.Main(
        [
            html.H1("Dash demo"),
            html.Ul(
                [
                    html.Li(f"Dash {version('dash')}"),
                    html.Li(f"Python {platform.python_version()}"),
                    html.Li(f"Database {database_name}"),
                ]
            ),
            html.Label("Note", htmlFor="text"),
            dcc.Input(id="text", type="text", maxLength=200),
            html.Button("Add", id="add"),
            html.P(id="message", role="alert"),
            html.H2("Notes"),
            html.Ul(note_items(), id="notes"),
        ],
        style={"fontFamily": "system-ui, sans-serif", "maxWidth": "40rem", "margin": "3rem auto", "padding": "0 1rem"},
    )


app.layout = layout


@callback(
    Output("notes", "children"),
    Output("text", "value"),
    Output("message", "children"),
    Input("add", "n_clicks"),
    State("text", "value"),
    prevent_initial_call=True,
)
def add(_clicks, text):
    if not add_note(text or ""):
        return no_update, no_update, "A note has 1 to 200 characters."
    return note_items(), "", ""


if __name__ == "__main__":
    app.run()
