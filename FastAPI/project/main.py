import fastapi

app = fastapi.FastAPI()


@app.get("/")
def index() -> dict[str, str]:
    return {"fastapi": fastapi.__version__}
