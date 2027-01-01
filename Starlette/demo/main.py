import platform

import starlette
from starlette.applications import Starlette
from starlette.concurrency import run_in_threadpool
from starlette.exceptions import HTTPException
from starlette.requests import Request
from starlette.responses import RedirectResponse, Response
from starlette.routing import Route
from starlette.templating import Jinja2Templates

from database import add_note, database_name, latest_notes
from same_origin import is_same_origin

templates = Jinja2Templates(directory="templates")


# Starlette runs functions without async in threads, where they may wait for the database
def index(request: Request) -> Response:
    return templates.TemplateResponse(
        request,
        "index.html",
        {
            "framework": "Starlette",
            "version": starlette.__version__,
            "python": platform.python_version(),
            "database": database_name,
            "notes": latest_notes(),
        },
    )


async def add(request: Request) -> Response:
    if not is_same_origin(request.headers.get("origin"), request.headers.get("host")):
        raise HTTPException(403)
    async with request.form() as form:
        text = str(form.get("text", ""))
    if not await run_in_threadpool(add_note, text):
        raise HTTPException(422, "A note has 1 to 200 characters")
    return RedirectResponse("/", status_code=303)


app = Starlette(routes=[Route("/", index), Route("/notes", add, methods=["POST"])])
