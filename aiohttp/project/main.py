import aiohttp
from aiohttp import web

routes = web.RouteTableDef()


@routes.get("/")
async def index(request: web.Request) -> web.Response:
    return web.json_response({"aiohttp": aiohttp.__version__})


app = web.Application()
app.add_routes(routes)
