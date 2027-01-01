import platform
from importlib.metadata import version
from pathlib import Path
from typing import Annotated

from litestar import Litestar, Request, get, post
from litestar.contrib.jinja import JinjaTemplateEngine
from litestar.enums import RequestEncodingType
from litestar.exceptions import HTTPException, PermissionDeniedException
from litestar.params import Body
from litestar.response import Redirect, Template
from litestar.template import TemplateConfig

from database import add_note, database_name, latest_notes
from same_origin import is_same_origin


# Both wait for the database, so Litestar runs them in threads
@get("/", sync_to_thread=True, include_in_schema=False)
def index() -> Template:
    return Template(
        "index.html",
        context={
            "framework": "Litestar",
            "version": version("litestar"),
            "python": platform.python_version(),
            "database": database_name,
            "notes": latest_notes(),
        },
    )


@post("/notes", sync_to_thread=True, include_in_schema=False)
def add(
    request: Request,
    data: Annotated[dict[str, str], Body(media_type=RequestEncodingType.URL_ENCODED)],
) -> Redirect:
    if not is_same_origin(request.headers.get("origin"), request.headers.get("host")):
        raise PermissionDeniedException()
    if not add_note(data.get("text", "")):
        raise HTTPException("A note has 1 to 200 characters", status_code=422)
    return Redirect("/", status_code=303)


app = Litestar(
    [index, add],
    template_config=TemplateConfig(directory=Path("templates"), engine=JinjaTemplateEngine),
)
