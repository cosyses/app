import asyncio
import platform

import tornado
from jinja2 import Environment, FileSystemLoader
from tornado.options import define, options, parse_command_line
from tornado.web import Application, HTTPError, RequestHandler

from database import add_note, database_name, latest_notes
from same_origin import is_same_origin

define("port", default=8888, help="HTTP port")
define("debug", default=False, help="Reload changed files and show errors")

templates = Environment(loader=FileSystemLoader("templates"), autoescape=True)


# The database is asked in a thread, so other requests do not wait for it
class IndexHandler(RequestHandler):
    async def get(self) -> None:
        self.write(
            templates.get_template("index.html").render(
                framework="Tornado",
                version=tornado.version,
                python=platform.python_version(),
                database=database_name,
                notes=await asyncio.to_thread(latest_notes),
            )
        )


class NotesHandler(RequestHandler):
    async def post(self) -> None:
        if not is_same_origin(self.request.headers.get("Origin"), self.request.headers.get("Host")):
            raise HTTPError(403)
        if not await asyncio.to_thread(add_note, self.get_body_argument("text", "")):
            raise HTTPError(422, reason="A note has 1 to 200 characters")
        self.redirect("/", status=303)


def create_app(debug: bool = False) -> Application:
    return Application([("/", IndexHandler), ("/notes", NotesHandler)], debug=debug)


async def main() -> None:
    parse_command_line()
    create_app(options.debug).listen(options.port)
    await asyncio.Event().wait()


if __name__ == "__main__":
    asyncio.run(main())
