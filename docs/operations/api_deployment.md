# API Deployment

Deploying the Knowledge API and MetaInformAnt API.

## Container deployment

Build from the repository root. The Dockerfile pins the Python base and uv
builder by image digest. The API packages and optional storage clients come
from `uv.lock` with the `api` extra. The image replaces the base pip with a
hash-verified wheel. The builder verifies its setuptools wheel separately and
copies only the finished virtual environment into the runtime stage. The build
context includes the package, API source, README, and dependency definitions.

```bash
docker build -t active-inferants .
docker run --rm -p 127.0.0.1:8000:8000 active-inferants
```

When an HTTPS proxy uses a custom certificate authority, provide your system's
combined CA bundle as a BuildKit secret. The pip and uv install steps use the
bundle for TLS verification during the build. The bundle stays out of the image.

```bash
docker build --secret id=proxy_ca,src=/path/to/ca-certificates.crt -t active-inferants .
```

The image runs the Knowledge API by default. To run MetaInformAnt instead,
override the command with `uvicorn 6_API.MetaInformAnt_API:app --host 0.0.0.0
--port 8001` and publish port 8001. Set the service's API key and database
variables before publishing either port.

Run the image smoke check before preparing a deployment. It starts both APIs on
loopback, checks CRUD against the default SQLite file, and verifies that all
four optional secondary stores can be unavailable without losing writes. The
container requires no network access or test dependencies.

```bash
image_id=$(docker image inspect --format '{{.Id}}' active-inferants)
docker run --rm -i --network none "$image_id" python - < scripts/smoke_api_image.py
```

Record the image ID and architecture when qualifying a build. Collect package
versions from that same image for the OS, system pip, and Python application
dependency advisory scan.

```bash
docker image inspect --format '{{.Id}} {{.Os}}/{{.Architecture}}' "$image_id"
docker run --rm --network none "$image_id" cat /etc/os-release
docker run --rm --network none "$image_id" dpkg-query -W \
  -f='${binary:Package}\t${source:Package}\t${source:Version}\n'
docker run --rm --network none "$image_id" /usr/local/bin/python -m pip --version
docker run --rm --network none "$image_id" python -c 'from importlib.metadata import distributions; print("\n".join(sorted(f"{p.name}=={p.version}" for p in distributions())))'
```

## Local installation

Use Python 3.12 and the uv version documented in the [run guide](../RUN_GUIDE.md).
Install the same locked runtime packages from the repository root.

```bash
uv sync --locked --no-dev --extra api
```

`requirements.txt` lists supported ranges for compatibility pip installs and
also includes benchmarking dependencies. The image uses the reviewed
`uv.lock` and the `api` extra for its deployment dependencies.

## Database Setup

The Knowledge API uses SQLAlchemy with SQLite by default
(`sqlite:///./knowledge.db`). Point it at PostgreSQL or another RDBMS via the
`KNOWLEDGE_DB_URL` environment variable.

| Store | Environment Variable | Default Connection |
|-------|---------------------|--------------------|
| Primary RDBMS | `KNOWLEDGE_DB_URL` | `sqlite:///./knowledge.db` (SQLite) |
| MongoDB (secondary) | `KNOWLEDGE_MONGO_URL` | *(disabled)* |
| Redis (secondary) | `KNOWLEDGE_REDIS_URL` | *(disabled)* |
| Neo4j (secondary) | `KNOWLEDGE_NEO4J_URL` | *(disabled)* |
| Elasticsearch (secondary) | `KNOWLEDGE_ES_URL` | *(disabled)* |

Set the corresponding URL to enable each secondary. Keep ASGI lifespan
support enabled so the worker creates and closes its clients. A secondary
failure logs a warning and leaves the committed SQL change in place.

## Running

Run either command from the repository root.

```bash
# Knowledge API
.venv/bin/uvicorn 6_API.Knowledge_API:app --host 0.0.0.0 --port 8000 --reload

# MetaInformAnt API
.venv/bin/uvicorn 6_API.MetaInformAnt_API:app --host 0.0.0.0 --port 8001 --reload
```

## API Documentation

Once running, visit:
- Knowledge API: `http://localhost:8000/api/docs`
- MetaInformAnt API: `http://localhost:8001/api/docs`

ReDoc is available at `/api/redoc` and the OpenAPI schema at `/api/openapi.json`.

## Authentication

Set `KNOWLEDGE_API_KEY` (Knowledge API) or `META_API_KEY` (MetaInformAnt API)
to enable API-key authentication. When set, mutating requests must carry the
key in the `X-API-Key` header:

```bash
curl -H "X-API-Key: your-secret-key" \
  -X POST http://localhost:8000/api/knowledge/ \
  -H "Content-Type: application/json" \
  -d '{"source": "demo", "content": {"note": "hello"}}'
```

Without a key the Knowledge API returns 503 for CRUD and listing unless
`KNOWLEDGE_ALLOW_INSECURE` is explicitly enabled for local development.
The MetaInformAnt API permits local access without a configured key. Set
each service's key before deployment.
