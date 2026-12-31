from importlib.metadata import version

from dash import Dash, html

app = Dash(__name__, title="Dash")
server = app.server
app.layout = html.Main([html.H1("Dash"), html.P(f"Dash {version('dash')}")])

if __name__ == "__main__":
    app.run()
