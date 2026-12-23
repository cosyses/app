import os
import platform
from importlib.metadata import version

from flask import Flask, abort, redirect, render_template, request, url_for

from database import add_note, database_name, latest_notes
from same_origin import is_same_origin

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY")


@app.get("/")
def index():
    return render_template(
        "index.html",
        framework="Flask",
        version=version("flask"),
        python=platform.python_version(),
        database=database_name,
        notes=latest_notes(),
    )


@app.post("/notes")
def add():
    if not is_same_origin(request.headers.get("Origin"), request.host):
        abort(403)
    if not add_note(request.form.get("text", "")):
        abort(422)
    return redirect(url_for("index"), code=303)
