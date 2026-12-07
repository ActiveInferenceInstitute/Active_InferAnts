# Active InferAnts API runtime image
FROM ghcr.io/astral-sh/uv:0.13.7@sha256:96f40d3904aad8d0bd010539001d36c8e2188b981e1334471a90c4a1d93bb490 AS uv
FROM python:3.12.15-slim@sha256:a0f57064cbdcd6285fa45f51237ab0b35ea8ebaed06a1f5973e89e19dfb86704 AS python

RUN python -m pip install --no-cache-dir --no-deps \
    'pip @ https://files.pythonhosted.org/packages/07/25/ee8c38ae72d66b844ce8eb9711ba905dba21ca1a8a0c960057c41cd23337/pip-26.3-py3-none-any.whl#sha256=f3b60b20ffaadd4415ed7957212a38ac63fa4c5fa375bd0f4a797777940fad13'

FROM python AS build
WORKDIR /app
COPY --from=uv /uv /usr/local/bin/uv
ENV UV_PYTHON_DOWNLOADS=never UV_LINK_MODE=copy
COPY pyproject.toml uv.lock README.md ./
COPY active_infer_ants ./active_infer_ants
COPY 6_API ./6_API

# The lock owns the runtime graph. Build the local package with a verified
# setuptools wheel, then remove that build-only dependency from the venv.
RUN uv sync --locked --no-dev --extra api --no-install-project --no-build \
    && uv pip install --python .venv/bin/python --no-deps \
        'setuptools @ https://files.pythonhosted.org/packages/ef/55/6dc6d6bb953bdfc52519a0059592c52b6e3b8ad51cf8256dffceb55b0610/setuptools-84.2.1-py3-none-any.whl#sha256=ca140b45d5325a9478f880e351484f62fef15f336462e449ca0c03c873d589c2' \
    && uv pip install --python .venv/bin/python --no-deps --no-build-isolation . \
    && uv pip uninstall --python .venv/bin/python setuptools

FROM python AS runtime
WORKDIR /app
COPY --from=build /app/.venv /app/.venv
COPY 6_API ./6_API
ENV PATH="/app/.venv/bin:$PATH"
EXPOSE 8000
CMD ["uvicorn", "6_API.Knowledge_API:app", "--host", "0.0.0.0", "--port", "8000"]
