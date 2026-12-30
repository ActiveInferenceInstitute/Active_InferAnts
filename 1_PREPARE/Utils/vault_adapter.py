"""Reserved Vault interface. No external credentials or client are loaded."""

from __future__ import annotations

from .security_base import SecurityServiceBase


class VaultManager:
    """Retain the service interface without implying a configured Vault backend."""

    def __init__(self, service: SecurityServiceBase):
        self.service = service

    def rotate_credentials(self, service_type: str):
        raise NotImplementedError("Vault credential rotation is not implemented")

    def create_ephemeral_credentials(self, service: str, ttl: str = "1h"):
        raise NotImplementedError("Vault credential issuance is not implemented")

    def rotate_ca_certificates(self):
        raise NotImplementedError("Vault CA rotation is not implemented")
