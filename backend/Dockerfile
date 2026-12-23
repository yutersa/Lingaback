FROM python:3.15-slim AS builder

COPY --from=ghcr.io/astral-sh/uv:0.7.12 /uv /usr/local/bin/uv

ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_NO_BUILD=1 \
    UV_PYTHON=/usr/local/bin/python3.15 \
    UV_PYTHON_DOWNLOADS=never

WORKDIR /app

COPY backend/pyproject.toml backend/uv.lock ./
RUN uv sync --locked --no-dev --no-install-project --no-editable \
    && find /app/.venv -type d -name '__pycache__' -exec rm -rf {} + \
    && find /app/.venv -type f -name '*.so' -exec sh -c 'command -v strip >/dev/null 2>&1 && strip --strip-unneeded "$1" || true' _ {} \;

FROM python:3.15-slim AS migrations

COPY --from=ghcr.io/astral-sh/uv:0.7.12 /uv /usr/local/bin/uv

RUN groupadd --system yazykoved \
    && useradd --system --gid yazykoved --no-create-home --shell /usr/sbin/nologin yazykoved

ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_NO_BUILD=1 \
    UV_PYTHON=/usr/local/bin/python3.15 \
    UV_PYTHON_DOWNLOADS=never \
    PATH="/app/.venv/bin:$PATH" \
    PYTHONPATH="/app"

WORKDIR /app

COPY backend/pyproject.toml backend/uv.lock backend/alembic.ini ./
RUN uv sync --locked --no-dev --group migrations --no-install-project --no-editable
COPY --chown=yazykoved:yazykoved backend/app /app/app
COPY --chown=yazykoved:yazykoved contracts /contracts
COPY --chown=yazykoved:yazykoved content /content
RUN chown -R yazykoved:yazykoved /app/.venv

USER yazykoved
ENTRYPOINT ["alembic", "upgrade", "head"]

FROM python:3.15-slim AS runtime

RUN groupadd --system yazykoved \
    && useradd --system --gid yazykoved --no-create-home --shell /usr/sbin/nologin yazykoved

WORKDIR /app

COPY --from=builder --chown=yazykoved:yazykoved /app/.venv /app/.venv
COPY --chown=yazykoved:yazykoved backend/app /app/app
COPY --chown=yazykoved:yazykoved contracts /app/contracts
COPY --chown=yazykoved:yazykoved content /content

ENV PATH="/app/.venv/bin:$PATH" \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    ERROR_CATALOG_PATH="/app/contracts/error_catalog.json"

USER yazykoved
EXPOSE 8000

CMD ["sh", "-c", "exec uvicorn app.main:app --host 0.0.0.0 --port \"${PORT:-8000}\" --workers \"${WEB_CONCURRENCY:-2}\" --proxy-headers --forwarded-allow-ips \"${FORWARDED_ALLOW_IPS:-127.0.0.1}\" --no-access-log"]
