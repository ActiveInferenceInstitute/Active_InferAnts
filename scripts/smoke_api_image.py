"""Check the API runtime from its own Python environment and application directory."""

import contextlib
import http.client
import json
import os
import socket
import sqlite3
import subprocess
import sys
import tempfile
import time
from pathlib import Path


def request(port, path, expected_status, *, method="GET", payload=None, timeout=60):
    connection = http.client.HTTPConnection("127.0.0.1", port, timeout=timeout)
    try:
        body = None if payload is None else json.dumps(payload)
        connection.request(method, path, body, {"Content-Type": "application/json"})
        response = connection.getresponse()
        if response.status != expected_status:
            raise RuntimeError(
                f"{method} {path} returned {response.status}, expected {expected_status}"
            )
        return json.loads(response.read())
    finally:
        connection.close()


@contextlib.contextmanager
def serve(app, health, expected_health, state_dir, settings):
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        port = listener.getsockname()[1]
    log = state_dir / f"{app}.log"
    command = [
        sys.executable,
        "-m",
        "uvicorn",
        f"6_API.{app}:app",
        "--app-dir",
        str(Path.cwd()),
        "--host",
        "127.0.0.1",
        "--port",
        str(port),
    ]
    with log.open("w") as output:
        process = subprocess.Popen(
            command,
            cwd=state_dir,
            env={"PATH": os.defpath, **settings},
            stdout=output,
            stderr=subprocess.STDOUT,
        )
        try:
            deadline = time.monotonic() + 45
            while process.poll() is None and time.monotonic() < deadline:
                try:
                    health_response = request(port, health, 200, timeout=2)
                except OSError:
                    time.sleep(0.2)
                    continue
                if health_response.get("status") != expected_health:
                    raise RuntimeError(f"{app} returned unexpected health data")
                break
            else:
                raise RuntimeError(f"{app} failed to become healthy")
            yield port, log
        except Exception:
            print(log.read_text(), file=sys.stderr)
            raise
        finally:
            process.terminate()
            try:
                process.wait(timeout=10)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()


def main():
    # Bind without listening to guarantee that the simulated stores refuse connections.
    with tempfile.TemporaryDirectory() as directory, socket.socket() as offline_store:
        offline_store.bind(("127.0.0.1", 0))
        address = f"127.0.0.1:{offline_store.getsockname()[1]}"
        state_dir = Path(directory)
        settings = {
            "KNOWLEDGE_MONGO_URL": f"mongodb://{address}/",
            "KNOWLEDGE_REDIS_URL": f"redis://{address}/0",
            "KNOWLEDGE_ES_URL": f"http://{address}",
            "KNOWLEDGE_NEO4J_URL": f"bolt://{address}",
            "KNOWLEDGE_NEO4J_PASSWORD": "smoke-test-only",
        }
        with serve("Knowledge_API", "/api/health", "ok", state_dir, settings) as (
            port,
            log,
        ):
            source = "api-image-smoke"
            item_path = f"/api/knowledge/{source}"
            item = {"source": source, "content": {"value": 1}}
            request(port, "/api/knowledge/", 201, method="POST", payload=item)
            request(port, "/api/knowledge/", 409, method="POST", payload=item)
            if request(port, item_path, 200)["content"] != item["content"]:
                raise RuntimeError(
                    "Knowledge API read did not return the created record"
                )
            item["content"] = {"value": 2}
            request(port, item_path, 200, method="PUT", payload=item)
            with contextlib.closing(
                sqlite3.connect(state_dir / "knowledge.db")
            ) as database:
                row = database.execute(
                    "SELECT content FROM knowledge_items WHERE source = ?", (source,)
                ).fetchone()
            if row is None or json.loads(row[0]) != item["content"]:
                raise RuntimeError("The updated record was absent from default SQLite")
            request(port, item_path, 200, method="DELETE")
            request(port, item_path, 404)
            messages = log.read_text()
            for store in ("Mongo", "Redis", "Elasticsearch", "Neo4j"):
                if f"{store} write failed:" not in messages:
                    raise RuntimeError(
                        f"Missing unavailable-store evidence for {store}"
                    )
        print(
            "Knowledge API health and default SQLite CRUD passed with four unreachable stores"
        )
        with serve("MetaInformAnt_API", "/api/v1/health", "healthy", state_dir, {}):
            print("MetaInformAnt API health passed")


if __name__ == "__main__":
    main()
