from importlib.metadata import version

from litestar import Litestar, get


@get("/", sync_to_thread=False)
def index() -> dict[str, str]:
    return {"litestar": version("litestar")}


app = Litestar([index])
