"""Validated tier defaults and named configuration templates."""

from enum import Enum
from typing import Any

from pydantic import Field

# Support the installed namespace package and the existing flat phase import.
if __package__ and "." in __package__:
    from ..Utils.security_base import SecurityConfigSchema
else:
    from Utils.security_base import SecurityConfigSchema


class EnvironmentTier(Enum):
    PRODUCTION = "prod"
    STAGING = "stage"
    DEVELOPMENT = "dev"


class ProductionSecurityPolicy(SecurityConfigSchema):
    """Validate tier defaults and explicit overrides together under Pydantic v2."""

    tier: EnvironmentTier = EnvironmentTier.PRODUCTION
    audit_log_retention: int | None = Field(default=None, gt=0)
    encryption_required: bool = False
    right_to_be_forgotten: bool = False
    audit_log_encryption: bool = False

    def __init__(
        self, tier: EnvironmentTier = EnvironmentTier.PRODUCTION, **settings: Any
    ):
        tier = EnvironmentTier(tier)
        defaults = {
            EnvironmentTier.PRODUCTION: {
                "min_password_length": 16,
                "hash_iterations": 1_200_000,
                "key_rotation_interval": 30,
                "allowed_algorithms": {
                    "encryption": ["AES-256-GCM", "ChaCha20-Poly1305"],
                    "hashing": ["argon2", "scrypt"],
                },
                "audit_log_retention": 365,
            },
            EnvironmentTier.STAGING: {
                "hash_iterations": 600_000,
                "key_rotation_interval": 60,
            },
            EnvironmentTier.DEVELOPMENT: {
                "min_password_length": 8,
                "hash_iterations": 100_000,
                "audit_log_retention": 7,
            },
        }
        super().__init__(tier=tier, **(defaults[tier] | settings))


class CompliancePreset:
    """Configuration examples only. These flags do not establish compliance."""

    @classmethod
    def hipaa_compliant(cls) -> ProductionSecurityPolicy:
        return ProductionSecurityPolicy(
            audit_log_retention=6 * 365,
            encryption_required=True,
            allowed_algorithms={
                "encryption": ["AES-256-GCM"],
                "hashing": ["argon2"],
            },
        )

    @classmethod
    def gdpr_compliant(cls) -> ProductionSecurityPolicy:
        return ProductionSecurityPolicy(
            data_anonymization=True,
            right_to_be_forgotten=True,
            audit_log_encryption=True,
        )
