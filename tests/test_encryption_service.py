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
