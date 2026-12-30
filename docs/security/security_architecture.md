# Security Architecture

Layered security infrastructure in `1_PREPARE/Utils/`.

## Local utilities and provider boundaries

| Module | Available behavior |
|---|---|
| `security_base.py` | Shared Pydantic configuration and service logging |
| `encryption.py` | [Fernet and rotation history](cryptographic_primitives.md#local-key-handling) |
| `compression.py` | JSON and zlib. Optional scanning requires a caller-supplied object with `instream(stream)`. A scan must return an `OK` stream status. |
| `security_mesh.py` | In-process counters, a directed interaction graph and an optional caller-supplied scoring function. HTTP export is unsupported. |
| `security_monitor.py` | Analysis helpers for supplied log records. Incident response requires external implementations. |
| `security_orchestrator.py` | Runs supplied policy checks and invokes configured handlers for failed categories. A missing provider or handler raises `NotImplementedError`. |
| `vault_adapter.py` | Reserved interface. Credential issuance, rotation and CA management raise `NotImplementedError`. |

Importing these modules does not start a listener or connect to a scanner or
secret store. Service owners provide any necessary integrations separately.
The local counters and logs provide no external delivery guarantee.

## Tier and preset settings

`1_PREPARE/configs/security_policy.py` builds validated configuration models
for production, staging and development. The legacy HIPAA and GDPR preset
names identify example settings only. Selecting a preset neither enforces
its flags nor establishes regulatory compliance.

## Cognitive Security

`1_PREPARE/General/CogSec.py` provides cognitive security using `ActiveNestmate`/`ActiveColony` agent types for adversarial simulation.

## API Security

`6_API/Knowledge_API.py` enforces:
- API Key authentication (`X-API-Key` header)
- CORS middleware
- Input validation via Pydantic models
