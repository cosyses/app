import platform
from datetime import datetime
from typing import Annotated

import fastapi
from fastapi import FastAPI, Form, Header, HTTPException, Request
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates
from pydantic import BaseModel

from database import add_note, database_name, latest_notes
from same_origin import is_same_origin

app = FastAPI(title="FastAPI demo")
templates = Jinja2Templates(directory="templates")


class NoteOut(BaseModel):
    id: int
    text: str
    created: datetime


@app.get("/", response_class=HTMLResponse, include_in_schema=False)
def index(request: Request):
    return templates.TemplateResponse(
        request,
        "index.html",
        {
            "framework": "FastAPI",
            "version": fastapi.__version__,
            "python": platform.python_version(),
            "database": database_name,
            "notes": latest_notes(),
        },
    )


@app.post("/notes", include_in_schema=False)
def add(
    text: Annotated[str, Form()] = "",
    origin: Annotated[str | None, Header()] = None,
    host: Annotated[str | None, Header()] = None,
):
    if not is_same_origin(origin, host):
        raise HTTPException(403)
    if not add_note(text):
        raise HTTPException(422, "A note has 1 to 200 characters")
    return RedirectResponse("/", status_code=303)


@app.get("/api/notes", response_model=list[NoteOut])
def api_notes():
    """The latest 20 notes"""
    return latest_notes()
