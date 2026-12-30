import base64
import hmac
import logging
import os
import time
from typing import Optional, Tuple, Type, Union

from cryptography.fernet import Fernet, InvalidToken, MultiFernet
from cryptography.hazmat.backends import default_backend
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC

from .security_base import SecurityConfigurationError, SecurityServiceBase


class EncryptionService(SecurityServiceBase):
    """
    Enhanced encryption service with key rotation support and security inheritance.
    Implements cryptographic best practices with defense in depth.
    """

    KEY_ROTATION_TRIGGERS = {
        'time_based': True,
        'usage_based': True,
        'max_operations': 1_000_000,
        'max_age_days': 90
    }

    # Public constants that shipped as defaults in earlier releases. They are
    # rejected so a deployment cannot silently reuse a shared, public key.
    KNOWN_DEFAULT_PASSWORDS = frozenset({b"this_is_a_secure_password"})
    KNOWN_DEFAULT_SALTS = frozenset({b"secure_salt"})

    SECRET_REF_PREFIX = "env:"

    @classmethod
    def _resolve_secret(cls, value: Union[bytes, str], kind: str) -> bytes:
        """Accept raw bytes or an ``env:VAR_NAME`` OS secret-store reference."""
        if isinstance(value, str):
            if not value.startswith(cls.SECRET_REF_PREFIX):
                raise SecurityConfigurationError(
                    f"{kind} must be bytes or a '{cls.SECRET_REF_PREFIX}<VAR>' reference"
                )
            var_name = value[len(cls.SECRET_REF_PREFIX):]
            env_value = os.environ.get(var_name) if var_name else None
            if not env_value:
                raise SecurityConfigurationError(
                    f"{kind} secret reference '{var_name}' is not set in the environment"
                )
            return env_value.encode("utf-8")
        if isinstance(value, (bytes, bytearray)):
            return bytes(value)
        raise SecurityConfigurationError(f"{kind} must be bytes or a secret reference")

    def __init__(
        self,
        service_name: str = "DefaultEncryptor",
        password: Optional[Union[bytes, str]] = None,
        salt: Optional[Union[bytes, str]] = None,
        iterations: int = 600_000,  # Updated to OWASP 2023 recommendation
        algorithm: Type[hashes.HashAlgorithm] = hashes.SHA512,
        logger: Optional[logging.Logger] = None,
        enable_rotation: bool = False,
        previous_keys: Optional[Tuple[bytes, ...]] = None,
        hsm_config: dict = None
    ):
        """
        Initialize with enhanced security parameters and rotation capabilities.

        ``password`` is required: supply raw bytes or an ``env:VAR_NAME``
        secret-store reference. ``salt`` may be omitted, in which case a fresh
        random per-install salt is generated and exposed as ``self.salt`` (it
        must be persisted by the caller if the key needs to be re-derived in a
        later process).

        :param enable_rotation: Enable support for key rotation/versioning
        :param previous_keys: Tuple of historical keys for decryption
        :param hsm_config: Configuration for Hardware Security Module integration
        """
        super().__init__(service_name, logger)

        password, salt = self._validated_credentials(password, salt)
        self._iterations = iterations
        self._algorithm = algorithm
        self._enable_rotation = enable_rotation
        self._previous_keys = tuple(previous_keys or ()) if enable_rotation else ()
        self.salt = salt
        self.hsm = self._init_hsm(hsm_config) if hsm_config else None
        self.current_key = self._derive_key(password, salt, iterations, algorithm)
        self.fernet = self._init_fernet(self.current_key, self._previous_keys)
        self.key_version = 1  # Track key versions for rotation
        self.key_generation_time = time.time()
        self.operation_counter = 0
        # SecurityConfigSchema has no key_rotation_policy field; use the module's
        # own (defined) rotation policy so construction never AttributeErrors.
        self.rotation_policy = self.KEY_ROTATION_TRIGGERS

    def _validated_credentials(
        self, password: bytes | str | None, salt: bytes | str | None
    ) -> tuple[bytes, bytes]:
        """Apply the same secret resolution and checks at startup and rotation."""
        if password is None:
            raise SecurityConfigurationError(
                "EncryptionService requires a caller-supplied password (bytes) or "
                "'env:<VAR>' secret reference; deterministic defaults were removed"
            )
        password = self._resolve_secret(password, "password")
        if salt is None:
            salt = os.urandom(32)
        else:
            salt = self._resolve_secret(salt, "salt")

        try:
            self.validate_credentials(password, salt)
        except SecurityConfigurationError as e:
            self.logger.critical(f"Security config failure: {str(e)}")
            raise
        if password in self.KNOWN_DEFAULT_PASSWORDS:
            raise SecurityConfigurationError(
                "Refusing to use a known default password; supply a unique secret"
            )
        if salt in self.KNOWN_DEFAULT_SALTS:
            raise SecurityConfigurationError(
                "Refusing to use a known default salt; omit salt to generate a random one"
            )

        return password, salt

    def _init_fernet(self, primary: bytes, previous_keys: tuple[bytes, ...]):
        """MultiFernet writes with the first key and reads with the entire list."""
        if self._enable_rotation:
            return MultiFernet([Fernet(key) for key in (primary, *previous_keys)])
        return Fernet(primary)

    def _init_hsm(self, config: dict):
        """Initialize Hardware Security Module integration.

        No HSM driver is wired into the codebase yet; fail loud rather than
        reference an undefined ``HSMSession`` class.
        """
        raise NotImplementedError("HSM integration is not yet implemented")

    def _derive_key(
        self,
        password: bytes,
        salt: bytes,
        iterations: int,
        algorithm: Type[hashes.HashAlgorithm]
    ) -> bytes:
        """Key derivation with enhanced parameters and validation."""
        self.logger.debug("Deriving key with %s iterations", iterations)
        if self.hsm:
            return self.hsm.derive_key(password, salt, iterations, algorithm)
        kdf = PBKDF2HMAC(
            algorithm=algorithm(),
            length=32,  # Fernet requires a 32-byte url-safe base64 key
            salt=salt,
            iterations=iterations,
            backend=default_backend()
        )
        return base64.urlsafe_b64encode(kdf.derive(password))

    def rotate_key(self, new_password: bytes | str, new_salt: bytes | str) -> bytes:
        """Activate the replacement key and return the previous primary.

        Reject an unchanged primary without resetting its age or usage count.
        When rotation support is enabled, earlier keys remain available for
        decryption. Otherwise this operation replaces the sole active key.
        """
        password, salt = self._validated_credentials(new_password, new_salt)
        key = self._derive_key(password, salt, self._iterations, self._algorithm)
        old_key = self.current_key
        if hmac.compare_digest(key, old_key):
            raise SecurityConfigurationError("Rotation requires a different primary key")
        history = (old_key, *self._previous_keys) if self._enable_rotation else ()
        # Finish all fallible preparation before publishing the new state.
        cipher = self._init_fernet(key, history)
        generated = time.time()
        self.salt = salt
        self.current_key = key
        self._previous_keys = history
        self.fernet = cipher
        self.key_version += 1
        self.key_generation_time = generated
        self.operation_counter = 0
        self.logger.info("Key rotated to version %d", self.key_version)
        return old_key

    def encrypt(self, data: bytes) -> bytes:
        """
        Encrypts data with size validation and operation logging.
        """
        if not data:
            self.logger.error("Attempted to encrypt empty data")
            raise ValueError("Cannot encrypt empty data")
            
        self.logger.debug(f"Encrypting {len(data)} bytes")
        self._check_rotation_conditions()
        try:
            encrypted = self.fernet.encrypt(data)
            self.logger.info(f"Successfully encrypted {len(data)} bytes")
            return encrypted
        except Exception as e:
            self.logger.error(f"Encryption failed: {str(e)}")
            raise

    def decrypt(self, token: bytes) -> bytes:
        """
        Decrypts data with comprehensive error handling.
        """
        if not token:
            self.logger.error("Attempted to decrypt empty token")
            raise ValueError("Cannot decrypt empty token")

        self.logger.debug(f"Decrypting {len(token)} byte token")
        try:
            decrypted = self.fernet.decrypt(token)
            self.logger.info(f"Successfully decrypted {len(token)} bytes")
            return decrypted
        except InvalidToken as e:
            self.logger.error("Decryption failed - invalid token")
            raise ValueError("Invalid encryption token") from e
        except Exception as e:
            self.logger.error(f"Unexpected decryption error: {str(e)}")
            raise

    def _check_rotation_conditions(self):
        """Automated key rotation based on configured policies"""
        self.operation_counter += 1
        conditions = {
            'time': (time.time() - self.key_generation_time)
                    > self.KEY_ROTATION_TRIGGERS['max_age_days'] * 86400,
            'usage': self.operation_counter
                    > self.KEY_ROTATION_TRIGGERS['max_operations']
        }

        if any(conditions.values()):
            self.log_audit_event("KEY_ROTATION_TRIGGERED", conditions)
            # Automatic rotation needs a new secret; that cannot be derived
            # internally, so surface a loud warning instead of calling the
            # argon2-style rotate_key() with missing arguments.
            self.logger.warning(
                "Key rotation policy conditions met; rotate_key() must be invoked "
                "with a new password by the operator."
            )

    @classmethod
    def enable_fips_mode(cls):
        """Configure for FIPS 140-3 compliance.

        The underlying config object is not a mutable mapping, so the previous
        ``cls._config.update(...)`` call could never work. Fail loud until a real
        FIPS configuration path is wired in.
        """
        raise NotImplementedError(
            "FIPS 140-3 mode configuration is not yet implemented; supply a "
            "FIPS-validated algorithm/iteration set when constructing the service."
        )

    def create_quantum_resistant_keypair(self):
        """Legacy name returning a classical private key from the library."""
        from .quantum_security import PostQuantumCrypto
        pqc = PostQuantumCrypto()
        return pqc.generate_key_pair()

    def hybrid_encrypt(self, data: bytes) -> bytes:
        """No reversible hybrid format or decryptor is available."""
        raise NotImplementedError("Hybrid encryption is not implemented")
