import os
from datetime import datetime, timezone

from sqlalchemy import Column, DateTime, Integer, String, create_engine, select
from sqlalchemy.orm import Session, declarative_base

# Pynecone needs SQLAlchemy 1.4
engine = create_engine(os.environ.get("DATABASE_URL") or "sqlite:///app.db", pool_pre_ping=True, future=True)
database_name = "PostgreSQL" if engine.dialect.name == "postgresql" else "SQLite"

Base = declarative_base()


class Note(Base):
    __tablename__ = "note"

    id = Column(Integer, primary_key=True)
    text = Column(String(200), nullable=False)
    created = Column(DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc))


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
