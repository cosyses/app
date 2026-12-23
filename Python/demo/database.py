import os
from datetime import datetime, timezone

from sqlalchemy import DateTime, String, create_engine, select
from sqlalchemy.engine import make_url
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column

url = make_url(os.environ.get("DATABASE_URL") or "sqlite:///app.db")
if url.drivername == "postgresql":
    url = url.set(drivername="postgresql+psycopg")

engine = create_engine(url, pool_pre_ping=True)
database_name = "PostgreSQL" if engine.dialect.name == "postgresql" else "SQLite"


class Base(DeclarativeBase):
    pass


class Note(Base):
    __tablename__ = "note"

    id: Mapped[int] = mapped_column(primary_key=True)
    text: Mapped[str] = mapped_column(String(200))
    created: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))


def latest_notes() -> list[Note]:
    with Session(engine) as session:
        return list(session.scalars(select(Note).order_by(Note.id.desc()).limit(20)))


def add_note(text: str) -> bool:
    text = text.strip()
    if not text or len(text) > 200:
        return False
    with Session(engine) as session:
        session.add(Note(text=text))
        session.commit()
    return True


def create_tables() -> None:
    Base.metadata.create_all(engine)


# Run once by the installation, before the server starts its processes
if __name__ == "__main__":
    create_tables()
