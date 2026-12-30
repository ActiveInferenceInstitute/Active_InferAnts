# Knowledge API

FastAPI-based knowledge management service with a SQL-first primary store and best-effort secondary stores.

## Technology Stack

| Component | Technology |
|-----------|-----------|
| Framework | FastAPI |
| Primary store | SQLAlchemy (SQLite by default; set `KNOWLEDGE_DB_URL` for PostgreSQL or another RDBMS) |
| Document store | MongoDB via `pymongo` (best-effort secondary store) |
| Secondary copy | Redis via `redis`: best-effort write copy, not a read-through cache |
| Graph DB | Neo4j via the `neo4j` driver (best-effort secondary store) |
| Search | Elasticsearch via the `elasticsearch` client (best-effort secondary store) |
| Auth | `APIKeyHeader` (`X-API-Key`), with an explicit local development opt-out |
| Docs | Auto-generated OpenAPI at `/api/docs` (Swagger UI) and `/api/redoc` |

## Authentication

Set `KNOWLEDGE_API_KEY` to require a matching `X-API-Key` on every CRUD and
list route. Without a configured key these routes return 503 unless
`KNOWLEDGE_ALLOW_INSECURE` is explicitly enabled for local development.

## Configuration

All configuration is read from `KNOWLEDGE_*` environment variables (see the
`Config` class in the source). Notable settings:

| Variable | Default | Purpose |
|----------|---------|---------|
| `KNOWLEDGE_DB_URL` | `sqlite:///./knowledge.db` | Primary SQLAlchemy database URL |
| `KNOWLEDGE_MONGO_URL` | *(disabled)* | MongoDB secondary store |
| `KNOWLEDGE_REDIS_URL` | *(disabled)* | Redis secondary store |
| `KNOWLEDGE_ES_URL` | *(disabled)* | Elasticsearch secondary store |
| `KNOWLEDGE_NEO4J_URL` | *(disabled)* | Neo4j secondary store |
| `KNOWLEDGE_API_KEY` | *(empty)* | Required for authenticated access |
| `KNOWLEDGE_ALLOW_INSECURE` | `false` | Allow local use without a configured key |
| `KNOWLEDGE_ALLOW_ORIGINS` | `http://localhost:8000` | Comma-separated CORS origins (never `*`) |

## Execution and Consistency

Set each secondary URL explicitly to enable that store. The ASGI lifespan
creates one client per configured driver and closes it on shutdown. Empty
URLs and unavailable drivers leave the corresponding store disabled. Without
lifespan support the service uses SQL only.

Handlers, SQLAlchemy access and secondary clients are synchronous. SQL is the
authoritative primary; reads/lists query SQL only. Redis is not read as a cache.

Creates/updates commit SQL before best-effort secondary writes. Deletes commit
SQL before best-effort secondary removal. No distributed transaction, real-time
consistency, cache, retry or automatic-convergence guarantee is provided.

`PUT` body source must match the URL source; mismatch is 400 and renaming is
not implemented. Duplicate source creation, including a recognized commit-time
source uniqueness conflict, is 409. Unrelated database failures remain errors.
Failure paths roll back the current SQL transaction; rollback does not reverse
an already committed primary or secondary effect.

Secondary failures are logged and can leave absent/stale copies even when
primary mutation succeeds. SQL-only operation remains available without
optional stores. List uses `skip`/`limit` pagination; CORS remains restricted
to configured origins.

## Source

[`6_API/Knowledge_API.py`](https://github.com/ActiveInferenceInstitute/Active_InferAnts/blob/main/6_API/Knowledge_API.py)
