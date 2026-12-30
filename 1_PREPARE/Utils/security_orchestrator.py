"""Local policy dispatch. Checks and remediation belong to the caller."""

from __future__ import annotations

import logging
from collections.abc import Callable, Iterable, Mapping
from dataclasses import dataclass

from .security_base import SecurityConfigSchema

logger = logging.getLogger(__name__)


@dataclass(frozen=True)
class PolicyCheck:
    name: str
    category: str
    valid: bool


class SecurityAutomator:
    """Run explicitly configured checks and handle their failed results."""

    def __init__(
        self,
        config: SecurityConfigSchema,
        *,
        checks: Callable[[SecurityConfigSchema], Iterable[PolicyCheck]] | None = None,
        remediation_actions: Mapping[str, Callable[[PolicyCheck], None]] | None = None,
    ):
        self.config = config
        self.checks = checks
        self.remediation_actions = dict(remediation_actions or {})

    def enforce_policies(self) -> None:
        if self.checks is None:
            raise NotImplementedError("No policy check provider has been configured")
        for check in self.checks(self.config):
            if not check.valid:
                self._execute_remediation(check)

    def _execute_remediation(self, check: PolicyCheck) -> None:
        handler = self.remediation_actions.get(check.category)
        if handler is None:
            raise NotImplementedError(f"No remediation for category {check.category}")
        handler(check)
        logger.info("AUTO_REMEDIATION check=%s category=%s", check.name, check.category)
