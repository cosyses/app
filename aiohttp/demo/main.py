import asyncio
import platform

import aiohttp
from aiohttp import web
from jinja2 import Environment, FileSystemLoader

from database import add_note, database_name, latest_notes
from same_origin import is_same_origin

routes = web.RouteTableDef()
templates = Environment(loader=FileSystemLoader("templates"), autoescape=True)


# The database is asked in a thread, so other requests do not wait for it
@routes.get("/")
async def index(request: web.Request) -> web.Response:
    page = templates.get_template("index.html").render(
        framework="aiohttp",
        version=aiohttp.__version__,
        python=platform.python_version(),
        database=database_name,
        notes=await asyncio.to_thread(latest_notes),
    )
    return web.Response(text=page, content_type="text/html")


@routes.post("/notes")
async def add(request: web.Request) -> web.Response:
    if not is_same_origin(request.headers.get("Origin"), request.headers.get("Host")):
        raise web.HTTPForbidden()
    form = await request.post()
    if not await asyncio.to_thread(add_note, str(form.get("text", ""))):
        raise web.HTTPUnprocessableEntity(text="A note has 1 to 200 characters")
    raise web.HTTPSeeOther("/")


app = web.Application()
app.add_routes(routes)
