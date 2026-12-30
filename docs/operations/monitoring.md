# Monitoring

System monitoring and observability infrastructure.

## Security Monitoring

`1_PREPARE/Utils/security_monitor.py` analyzes supplied log records.
`SecurityTelemetry` keeps local counters and a graph of observed interactions.
`SecurityAutomator` invokes caller-supplied checks and handlers. Applications
must configure any connection between those components and any external
notification or metrics system. See the
[security architecture](../security/security_architecture.md).

## Logging

All modules use Python's `logging` module with configurable levels:

```python
import logging
logger = logging.getLogger(__name__)
logger.info("Operation completed")
```

Configuration via `config.json`:
```json
{"logging_level": "INFO"}
```

## eBPF Integration

For kernel-level observability, see the eBPF integration at `9_OTHER/eBPF/`.
