FROM ghcr.io/astral-sh/uv:python3.15-trixie-slim AS build

ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_DOWNLOADS=never \
    UV_CACHE_DIR=/root/.cache/uv

WORKDIR /workspace

RUN --mount=type=cache,target=/root/.cache/uv \
    --mount=type=bind,source=uv.lock,target=uv.lock \
    --mount=type=bind,source=pyproject.toml,target=pyproject.toml \
    uv sync --frozen --no-install-project --no-editable --no-dev

COPY pyproject.toml uv.lock ./
COPY app ./app

RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-editable --no-dev

# Relink Python to match DHI's path
RUN ln -sf /usr/bin/python3 /workspace/.venv/bin/python && \
    ln -sf /usr/bin/python3 /workspace/.venv/bin/python3 && \
    ln -sf /usr/bin/python3 /workspace/.venv/bin/python3.15 && \
    sed -i "s|^home = .*|home = /usr/bin|" /workspace/.venv/pyvenv.cfg

FROM ghcr.io/astral-sh/uv:python3.15-dhi AS app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/workspace/.venv/bin:${PATH}" \
    PYTHONPATH="/workspace"

WORKDIR /workspace

COPY --from=build /workspace/.venv /workspace/.venv
COPY --from=build /workspace/app /workspace/app

EXPOSE 8080
