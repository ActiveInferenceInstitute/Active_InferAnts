# Utilities

Security, compression, hashing, and general-purpose utility modules.

## Contents

- 📄 `AGENTS.md`
- 📄 `compression.py`
- 📄 `encryption.py`
- 📄 `hashing.py`
- 📄 `quantum_security.py`
- 📄 `security_base.py`
- 📄 `security_mesh.py`
- 📄 `security_monitor.py`
- 📄 `security_orchestrator.py`
- 📄 `vault_adapter.py`

## Local interfaces

- `EncryptionService` uses Fernet. Set `enable_rotation=True` to retain
  previous decryption keys in memory. Hybrid encryption is unsupported.
- `CompressionService` works locally with JSON and zlib. Pass an initialized
  `av_scanner` object implementing `instream(file_object)` to check decompressed
  bytes. A string cannot select a scanner or silently disable checks.
- `SecurityTelemetry` records in-process counters and graph edges. Supplying
  `anomaly_score` enables scoring. No HTTP server is started.
- `SecurityAutomator` requires a `checks(config)` callable and explicit
  handlers for any failed categories. `VaultManager` operations are reserved
  and raise `NotImplementedError`.

The [security architecture](../../docs/security/security_architecture.md)
describes the boundaries of these interfaces.

## Related

- Parent: [1_PREPARE](../README.md)
