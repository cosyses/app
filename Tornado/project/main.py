import asyncio

import tornado
from tornado.options import define, options, parse_command_line
from tornado.web import Application, RequestHandler

define("port", default=8888, help="HTTP port")
define("debug", default=False, help="Reload changed files and show errors")


class IndexHandler(RequestHandler):
    def get(self) -> None:
        self.write({"tornado": tornado.version})


async def main() -> None:
    parse_command_line()
    app = Application([("/", IndexHandler)], debug=options.debug)
    app.listen(options.port)
    await asyncio.Event().wait()


if __name__ == "__main__":
    asyncio.run(main())
