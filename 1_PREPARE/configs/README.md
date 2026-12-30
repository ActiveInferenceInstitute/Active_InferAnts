# Configurations

Configuration management for Active Inference simulations and model parameters.

## Contents

- 📄 `config.py`
- 📄 `meta_metaconfig.py`
- 📄 `metaconfig.py`
- 📄 `security_policy.py`

## Security policy

`ProductionSecurityPolicy` validates explicit settings together with tier
defaults. Its `tier` field accepts `EnvironmentTier` and the serialized
values `prod`, `stage` and `dev`. Retention uses days. Staging leaves
retention unspecified. Each `CompliancePreset` factory returns independent
example settings. A preset does not certify a deployment.

## Related

- Parent: [1_PREPARE](../README.md)
