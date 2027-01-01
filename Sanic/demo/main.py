import asyncio
import platform

import sanic
from jinja2 import Environment, FileSystemLoader
from sanic import HTTPResponse, Request, Sanic, html, redirect
from sanic.exceptions import Forbidden, SanicException

from database import add_note, database_name, latest_notes
from same_origin import is_same_origin

app = Sanic("demo")
templates = Environment(loader=FileSystemLoader("templates"), autoescape=True)


# The database is asked in a thread, so other requests do not wait for it
@app.get("/")
async def index(request: Request) -> HTTPResponse:
    return html(
        templates.get_template("index.html").render(
            framework="Sanic",
            version=sanic.__version__,
            python=platform.python_version(),
            database=database_name,
            notes=await asyncio.to_thread(latest_notes),
        )
    )


@app.post("/notes")
async def add(request: Request) -> HTTPResponse:
    if not is_same_origin(request.headers.get("origin"), request.headers.get("host")):
        raise Forbidden()
    if not await asyncio.to_thread(add_note, request.form.get("text", "")):
        raise SanicException("A note has 1 to 200 characters", status_code=422)
    return redirect("/", status=303)
