# Cryptographic Primitives

Cryptographic capabilities in `1_PREPARE/`.

## Modules

### `1_PREPARE/General/Cryptography.py`

| Capability | Implementation |
|------------|---------------|
| Hashing | `hashlib` (SHA-256, SHA-512) |
| HMAC | `hmac` for message authentication |
| Encoding | `base64` for transport encoding |

### `1_PREPARE/Utils/` Security Modules

| Module | Purpose |
|--------|---------|
| `hashing.py` | Cryptographic hash functions |
| `encryption.py` | Fernet encryption and optional MultiFernet decryption history |
| `quantum_security.py` | Legacy wrappers for classical X448 and X25519 operations |
| `vault_adapter.py` | Reserved Vault interface with unsupported operations |
| `compression.py` | JSON compression and bounded decompression |

## Local key handling

`EncryptionService` accepts caller-supplied password bytes or an `env:VAR`
reference. Persist the salt and derivation parameters securely if the service
must be recreated. `rotate_key` validates the replacement credentials and uses
the configured derivation parameters. If the derived primary is unchanged,
it raises `SecurityConfigurationError` and preserves the key history, version,
age and usage count. Successful rotation returns the previous key. The new
cipher writes with the new primary. With `enable_rotation=True` it can also
read tokens from previously configured and rotated keys. Otherwise the
replacement is the only active key. Rotation updates this service instance
only. It does not rewrite stored tokens or persist key history.

The legacy names `PostQuantumCrypto` and `create_quantum_resistant_keypair`
refer to classical library operations. Neither module supplies a reversible
hybrid format. Both `hybrid_encrypt` entry points raise `NotImplementedError`.
