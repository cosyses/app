import platform

import falcon
from jinja2 import Environment, FileSystemLoader

from database import add_note, database_name, latest_notes
from same_origin import is_same_origin

templates = Environment(loader=FileSystemLoader("templates"), autoescape=True)


class Index:
    def on_get(self, req: falcon.Request, resp: falcon.Response) -> None:
        resp.content_type = falcon.MEDIA_HTML
        resp.text = templates.get_template("index.html").render(
            framework="Falcon",
            version=falcon.__version__,
            python=platform.python_version(),
            database=database_name,
            notes=latest_notes(),
        )


class Notes:
    def on_post(self, req: falcon.Request, resp: falcon.Response) -> None:
        if not is_same_origin(req.get_header("Origin"), req.get_header("Host")):
            raise falcon.HTTPForbidden()
        form = req.get_media(default_when_empty={})
        if not add_note(str(form.get("text", ""))):
            raise falcon.HTTPUnprocessableEntity(description="A note has 1 to 200 characters")
        raise falcon.HTTPSeeOther("/")


app = falcon.App()
app.add_route("/", Index())
app.add_route("/notes", Notes())
