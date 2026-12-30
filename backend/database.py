import os
from pathlib import Path

from sqlalchemy import URL


def database_url() -> URL:
    """Use the password mounted for the current service (API or Alembic)."""
    return URL.create(
        "postgresql+psycopg",
        username=os.environ["DB_USERNAME"],
        password=Path("/run/secrets/db_password").read_text().rstrip("\r\n"),
        host=os.environ["DB_HOST"],
        port=int(os.environ["DB_PORT"]),
        database=os.environ["DB_DATABASE"],
    )
