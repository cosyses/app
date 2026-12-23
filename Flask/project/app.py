import os
from importlib.metadata import version

from flask import Flask

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY")


@app.get("/")
def index():
    return {"flask": version("flask")}
