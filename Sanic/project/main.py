import sanic
from sanic import HTTPResponse, Request, Sanic, json

app = Sanic("app")


@app.get("/")
async def index(request: Request) -> HTTPResponse:
    return json({"sanic": sanic.__version__})
