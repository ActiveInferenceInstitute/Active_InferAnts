"""Regression tests for EncryptionService credential handling."""

import os
import sys

import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if os.path.join(ROOT, "1_PREPARE") not in sys.path:
    sys.path.insert(0, os.path.join(ROOT, "1_PREPARE"))

from Utils.encryption import EncryptionService  # noqa: E402
from Utils.security_base import SecurityConfigurationError  # noqa: E402

TEST_PASSWORD = b"test-only-encryption-password"
TEST_SALT = b"test-only-salt-1234"


def _service(**kwargs):
    kwargs.setdefault("password", TEST_PASSWORD)
    kwargs.setdefault("salt", TEST_SALT)
    return EncryptionService(**kwargs)


def test_default_constructor_is_rejected():
    with pytest.raises(SecurityConfigurationError):
        EncryptionService()


def test_known_default_password_is_rejected():
    with pytest.raises(SecurityConfigurationError):
        _service(password=b"this_is_a_secure_password")


def test_known_default_salt_is_rejected():
    with pytest.raises(SecurityConfigurationError):
        _service(salt=b"secure_salt")


def test_round_trip_with_explicit_fixture_credentials():
    svc = _service()
    token = svc.encrypt(b"payload")
    assert svc.decrypt(token) == b"payload"


def test_omitted_salt_generates_random_per_install_salt():
    first = _service(salt=None)
    second = _service(salt=None)
    assert len(first.salt) >= 16
    assert first.salt != second.salt
    with pytest.raises(ValueError):
        first.decrypt(second.encrypt(b"payload"))


def test_env_secret_reference_is_supported(monkeypatch):
    monkeypatch.setenv("ANTS_TEST_ENCRYPTION_PASSWORD", TEST_PASSWORD.decode())
    svc = _service(password="env:ANTS_TEST_ENCRYPTION_PASSWORD")
    assert svc.decrypt(svc.encrypt(b"secret")) == b"secret"


def test_missing_env_secret_reference_is_rejected(monkeypatch):
    monkeypatch.delenv("ANTS_TEST_MISSING_PASSWORD", raising=False)
    with pytest.raises(SecurityConfigurationError):
        _service(password="env:ANTS_TEST_MISSING_PASSWORD")


def test_unsupported_hybrid_operations_fail_explicitly():
    from Utils.quantum_security import PostQuantumCrypto

    service = _service()
    with pytest.raises(NotImplementedError, match="[Hh]ybrid"):
        service.hybrid_encrypt(b"fixture")
    with pytest.raises(NotImplementedError, match="[Hh]ybrid"):
        PostQuantumCrypto.hybrid_encrypt(b"fixture", b"unused", b"unused")


def test_rotation_activates_the_new_cipher_and_preserves_history(monkeypatch):
    from cryptography.fernet import Fernet, InvalidToken
    from cryptography.hazmat.primitives import hashes

    previous = Fernet.generate_key()
    historical = Fernet(previous).encrypt(b"historical")
    parameters = {"algorithm": hashes.SHA3_512, "iterations": 600_001}
    service = _service(enable_rotation=True, previous_keys=(previous,), **parameters)
    first = service.current_key
    before = service.encrypt(b"first")
    service.key_generation_time = 0.0
    monkeypatch.setenv("ANTS_ROTATION_PASSWORD", "test-only-replacement-password")
    monkeypatch.setenv("ANTS_ROTATION_SALT", "test-only-replacement-salt")
    returned = service.rotate_key(
        "env:ANTS_ROTATION_PASSWORD", "env:ANTS_ROTATION_SALT"
    )
    assert returned == first
    assert service.salt == b"test-only-replacement-salt"
    assert service.key_version == 2 and service.key_generation_time > 0
    assert service.operation_counter == 0
    current = service.encrypt(b"second")
    with pytest.raises(InvalidToken):
        Fernet(first).decrypt(current)
    reloaded = _service(
        password=b"test-only-replacement-password", salt=service.salt, **parameters
    )
    assert reloaded.decrypt(current) == b"second"
    assert service.decrypt(before) == b"first"
    assert service.decrypt(historical) == b"historical"
    service.rotate_key(os.urandom(24), os.urandom(16))
    assert service.key_version == 3
    assert service.decrypt(before) == b"first"
    assert service.decrypt(current) == b"second"
    assert service.decrypt(historical) == b"historical"


def test_manual_rotation_without_history_retires_the_old_cipher():
    from cryptography.fernet import Fernet, InvalidToken

    service = _service()
    old_message = service.encrypt(b"before")
    old_key = service.rotate_key(os.urandom(24), os.urandom(16))
    new_message = service.encrypt(b"after")
    assert Fernet(service.current_key).decrypt(new_message) == b"after"
    with pytest.raises(InvalidToken):
        Fernet(old_key).decrypt(new_message)
    with pytest.raises(ValueError):
        service.decrypt(old_message)


@pytest.mark.parametrize("history", [False, True])
def test_rotation_rejects_unchanged_primary_without_resetting_state(
    monkeypatch, history
):
    monkeypatch.setenv("ANTS_ROTATION_PASSWORD", TEST_PASSWORD.decode())
    monkeypatch.setenv("ANTS_ROTATION_SALT", TEST_SALT.decode())
    service = _service(enable_rotation=history)
    token = service.encrypt(b"before")
    state = vars(service).copy()
    for credentials in (
        (TEST_PASSWORD, TEST_SALT),
        ("env:ANTS_ROTATION_PASSWORD", "env:ANTS_ROTATION_SALT"),
    ):
        with pytest.raises(SecurityConfigurationError, match="different primary key"):
            service.rotate_key(*credentials)
        assert vars(service) == state
        assert service.decrypt(token) == b"before"


def test_invalid_rotation_keeps_the_working_state(monkeypatch):
    monkeypatch.delenv("ANTS_ROTATION_MISSING", raising=False)
    service = _service(enable_rotation=True)
    token = service.encrypt(b"fixture")
    state = vars(service).copy()
    for password, salt in [
        (b"short", TEST_SALT),
        (TEST_PASSWORD, b"short"),
        (b"this_is_a_secure_password", TEST_SALT),
        (TEST_PASSWORD, b"secure_salt"),
        ("env:ANTS_ROTATION_MISSING", TEST_SALT),
        (TEST_PASSWORD, "env:ANTS_ROTATION_MISSING"),
    ]:
        with pytest.raises(SecurityConfigurationError):
            service.rotate_key(password, salt)
        assert vars(service) == state
        assert service.decrypt(token) == b"fixture"


def test_rotation_does_not_publish_a_partly_constructed_cipher(monkeypatch):
    service = _service(enable_rotation=True)
    token = service.encrypt(b"before")

    def unavailable(*args):
        raise ValueError("controlled cipher construction failure")

    monkeypatch.setattr(service, "_init_fernet", unavailable)
    state = vars(service).copy()
    with pytest.raises(ValueError, match="construction failure"):
        service.rotate_key(os.urandom(24), os.urandom(16))
    assert vars(service) == state
    assert service.decrypt(token) == b"before"
