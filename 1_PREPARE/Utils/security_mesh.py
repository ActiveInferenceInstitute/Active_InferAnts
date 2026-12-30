"""Process-local telemetry for explicitly supplied services."""

from __future__ import annotations

import logging
from collections import Counter
from collections.abc import Callable
from typing import Any

from networkx import DiGraph

logger = logging.getLogger(__name__)


class SecurityTelemetry:
    """Record local counters and service interactions without binding a socket."""

    def __init__(
        self,
        port: int | None = None,
        *,
        anomaly_score: Callable[[DiGraph], float] | None = None,
    ):
        if port is not None:
            raise NotImplementedError("An HTTP metrics exporter is not implemented")
        self.metrics: Counter[str] = Counter()
        self.service_graph = DiGraph()
        self.anomaly_score = anomaly_score

    def wrap_service(self, service: Any) -> Any:
        """Delegate to the configured instance, preserving its existing state."""
        metrics = self.metrics

        class InstrumentedService:
            def __getattr__(self, name):
                return getattr(service, name)

            def encrypt(self, data):
                metrics["encryption_ops"] += 1
                return service.encrypt(data)

            def decrypt(self, token):
                try:
                    return service.decrypt(token)
                except Exception:
                    metrics["decryption_failures"] += 1
                    raise

        return InstrumentedService()

    def track_service_interaction(self, source: str, target: str) -> None:
        self.service_graph.add_edge(source, target)
        if self.anomaly_score is None:
            return
        score = float(self.anomaly_score(self.service_graph))
        if not 0.0 <= score <= 1.0:
            raise ValueError("Anomaly score must be between zero and one")
        if score > 0.8:
            self.metrics["audit_events"] += 1
            logger.warning("SERVICE_GRAPH_ANOMALY confidence=%s", score)
