FROM python:3.13-slim@sha256:8ecf205d1da0963036b80808e1d91b2a92c6eb305ecf9e663b5b4934e33d0f1f AS base

WORKDIR /app
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PATH="/app/.venv/bin:$PATH"

RUN useradd --uid 1000 --create-home --user-group app
EXPOSE 8000

FROM base AS dependencies
COPY --from=ghcr.io/astral-sh/uv:0.14.0@sha256:63f073253f2826c7776cfd6072c08003422c4ada0ed87c7edc734ad2358f2c7f /uv /bin/uv
COPY pyproject.toml uv.lock ./

FROM dependencies AS development
ENV UV_LINK_MODE=copy
RUN chown app:app /app
USER app
RUN uv sync --locked
COPY . .
CMD ["uv", "run", "--locked", "uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000", "--reload"]

FROM dependencies AS builder
RUN uv sync --locked --no-dev

FROM base AS production
COPY --from=builder /app/.venv /app/.venv
COPY . .
USER app
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
