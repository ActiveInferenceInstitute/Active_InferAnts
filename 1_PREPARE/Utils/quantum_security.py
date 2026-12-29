from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import x448, x25519
from cryptography.hazmat.primitives.kdf.hkdf import HKDF


class PostQuantumCrypto:
    """Legacy name for classical X448 and X25519 library wrappers."""
    
    def __init__(self, algorithm: str = 'X448'):
        self.algorithm = algorithm
        self._validate_algorithm()
        
    def _validate_algorithm(self):
        if self.algorithm not in ['X448', 'X25519']:
            raise ValueError(
                f"Unsupported key exchange algorithm: {self.algorithm}"
            )

    def generate_key_pair(self):
        """Generate the selected private key using cryptography."""
        if self.algorithm == 'X448':
            return x448.X448PrivateKey.generate()
        return x25519.X25519PrivateKey.generate()

    def derive_shared_key(self, private_key, peer_public_key):
        """Derive a shared key with the selected library primitive."""
        shared_key = private_key.exchange(peer_public_key)
        return HKDF(
            algorithm=hashes.SHA512(),
            length=64,
            salt=None,
            info=b'quantum-key-derivation'
        ).derive(shared_key)

    def serialize_public_key(self, public_key):
        """Export public key for transmission"""
        return public_key.public_bytes(
            encoding=serialization.Encoding.Raw,
            format=serialization.PublicFormat.Raw
        )

    @classmethod
    def hybrid_encrypt(cls, data: bytes, traditional_key: bytes, quantum_key: bytes):
        """No reversible hybrid format or decryptor is available."""
        raise NotImplementedError("Hybrid encryption is not implemented")
