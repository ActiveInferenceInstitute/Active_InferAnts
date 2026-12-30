"""Local policy, provider-boundary and compression contracts."""

import importlib
import logging
import sys
from pathlib import Path
from types import SimpleNamespace

import pytest
from pydantic import ValidationError


@pytest.fixture
def policy(monkeypatch):
    monkeypatch.syspath_prepend(str(Path(__file__).resolve().parents[1] / "1_PREPARE"))
    return importlib.import_module("configs.security_policy")


@pytest.mark.parametrize(
    "name,minimum,iterations,interval,retention",
    [
        ("PRODUCTION", 16, 1_200_000, 30, 365),
        ("STAGING", 12, 600_000, 60, None),
        ("DEVELOPMENT", 8, 100_000, 90, 7),
    ],
)
def test_tier_models_validate_and_round_trip(
    policy, name, minimum, iterations, interval, retention
):
    tier = policy.EnvironmentTier[name]
    model = policy.ProductionSecurityPolicy(tier)
    assert model.tier is tier
    assert model.min_password_length == minimum
    assert model.hash_iterations == iterations
    assert model.key_rotation_interval == interval
    assert model.audit_log_retention == retention
    assert type(model).model_validate_json(model.model_dump_json()) == model
    with pytest.raises(ValidationError):
        policy.ProductionSecurityPolicy(tier, max_compression_ratio=101)


def test_presets_are_independent_validated_configuration(policy):
    hipaa = policy.CompliancePreset.hipaa_compliant()
    gdpr = policy.CompliancePreset.gdpr_compliant()
    assert hipaa.encryption_required and hipaa.audit_log_retention == 6 * 365
    assert hipaa.allowed_algorithms["encryption"] == ["AES-256-GCM"]
    assert gdpr.data_anonymization and gdpr.right_to_be_forgotten
    assert gdpr.audit_log_encryption and gdpr.audit_log_retention == 365
    assert not hipaa.data_anonymization and not gdpr.encryption_required
    assert hipaa.tier is gdpr.tier is policy.EnvironmentTier.PRODUCTION
    hipaa.allowed_algorithms["encryption"].clear()
    gdpr.allowed_algorithms["hashing"].clear()
    assert policy.ProductionSecurityPolicy().allowed_algorithms["hashing"] == [
        "argon2",
        "scrypt",
    ]
    assert policy.CompliancePreset.hipaa_compliant().allowed_algorithms[
        "encryption"
    ] == ["AES-256-GCM"]


def test_package_policy_uses_the_package_schema():
    module = importlib.import_module("1_PREPARE.configs.security_policy")
    base = importlib.import_module("1_PREPARE.Utils.security_base")
    assert isinstance(module.ProductionSecurityPolicy(), base.SecurityConfigSchema)


@pytest.mark.parametrize(
    "name", ["compression", "vault_adapter", "security_mesh", "security_orchestrator"]
)
def test_utilities_import_without_external_clients(name, monkeypatch):
    for driver in ("clamd", "hvac", "prometheus_client"):
        monkeypatch.setitem(sys.modules, driver, None)
    module = importlib.import_module(f"1_PREPARE.Utils.{name}")
    assert module.__name__.endswith(name)


def test_compression_uses_only_an_explicit_scanner(tmp_path, monkeypatch):
    module = importlib.import_module("1_PREPARE.Utils.compression")
    monkeypatch.setattr(
        module.CompressionService._config, "audit_log_path", str(tmp_path / "audit.log")
    )
    data = {"item": "local"}
    plain = module.CompressionService()
    compressed = plain.compress(data)
    assert plain.decompress(compressed) == data
    assert plain.validate_content_policy(data)
    with pytest.raises(module.SecurityConfigurationError):
        module.CompressionService(av_scanner="unconfigured")
    scanned = []

    def scan(stream):
        scanned.append(stream.read())
        return {"stream": ("OK", None)}

    scanner = SimpleNamespace(instream=scan)
    service = module.CompressionService(av_scanner=scanner)
    assert service.decompress(compressed) == data
    assert len(scanned) == 1 and b"local" in scanned[0]
    scanner.instream = lambda stream: {"stream": ("ERROR", None)}
    with pytest.raises(module.SecurityConfigurationError):
        service.decompress(compressed)
    with pytest.raises(module.SecurityConfigurationError):
        plain.decompress(compressed[:-1])


def test_integrations_fail_explicitly_without_providers():
    base = importlib.import_module("1_PREPARE.Utils.security_base")
    orchestration = importlib.import_module("1_PREPARE.Utils.security_orchestrator")
    vault = importlib.import_module("1_PREPARE.Utils.vault_adapter")
    policy = base.SecurityConfigSchema()
    automator = orchestration.SecurityAutomator(policy)
    with pytest.raises(NotImplementedError):
        automator.enforce_policies()
    manager = vault.VaultManager(
        base.SecurityServiceBase("fixture", enable_audit=False)
    )
    for method, args in (
        (manager.rotate_credentials, ("fixture",)),
        (manager.create_ephemeral_credentials, ("fixture",)),
        (manager.rotate_ca_certificates, ()),
    ):
        with pytest.raises(NotImplementedError):
            method(*args)


def test_orchestration_invokes_only_configured_local_handlers(caplog):
    module = importlib.import_module("1_PREPARE.Utils.security_orchestrator")
    config = module.SecurityConfigSchema()
    passing = module.PolicyCheck("pass", "local", True)
    failed = module.PolicyCheck("fail", "local", False)
    calls = []

    def checks(selected):
        assert selected is config
        return [passing, failed]

    automator = module.SecurityAutomator(
        config, checks=checks, remediation_actions={"local": calls.append}
    )
    with caplog.at_level(logging.INFO):
        automator.enforce_policies()
    assert calls == [failed]
    assert "AUTO_REMEDIATION" in caplog.text
    with pytest.raises(NotImplementedError, match="local"):
        module.SecurityAutomator(config, checks=checks).enforce_policies()


def test_telemetry_wraps_the_existing_service_without_opening_a_port(caplog):
    mesh = importlib.import_module("1_PREPARE.Utils.security_mesh")
    calls = []

    def failed(data):
        raise ValueError("controlled local failure")

    service = SimpleNamespace(
        encrypt=calls.append, decrypt=failed, service_name="fixture"
    )
    telemetry = mesh.SecurityTelemetry(anomaly_score=lambda graph: 1.0)
    wrapped = telemetry.wrap_service(service)
    wrapped.encrypt(b"local")
    assert calls == [b"local"] and wrapped.service_name == service.service_name
    with pytest.raises(ValueError):
        wrapped.decrypt(b"local")
    telemetry.track_service_interaction("a", "b")
    assert telemetry.service_graph.has_edge("a", "b")
    assert telemetry.metrics["encryption_ops"] == 1
    assert telemetry.metrics["decryption_failures"] == 1
    assert telemetry.metrics["audit_events"] == 1
    assert "SERVICE_GRAPH_ANOMALY" in caplog.text
    plain = mesh.SecurityTelemetry()
    plain.track_service_interaction("a", "b")
    assert plain.metrics["audit_events"] == 0
    with pytest.raises(NotImplementedError):
        mesh.SecurityTelemetry(port=9090)
