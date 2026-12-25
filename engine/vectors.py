#!/usr/bin/env python3
"""Write src/vectors.rs: what the self-test must get, from an independent implementation (OpenSSL).

Needs python3-cryptography. Run it only when selftest.rs changes. The signing keys are thrown away.
"""
import hashlib
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, padding, rsa, x25519
from cryptography.hazmat.primitives.ciphers.aead import AESGCM, ChaCha20Poly1305

LENGTHS = [*range(0, 301), 511, 512, 513, 1280, 1420, 4096, 16000]


def pattern(seed, length):
    out, x = bytearray(), (seed * 2654435761 + 1) & 0xFFFFFFFF
    for _ in range(length):
        x = (x * 1103515245 + 12345) & 0xFFFFFFFF
        out.append(x >> 16 & 0xFF)
    return bytes(out)


def aead(cipher, key_length):
    seen = hashlib.blake2s()
    for n in LENGTHS:
        box = cipher(pattern(n, key_length))
        seen.update(box.encrypt(pattern(n + 1, 12), pattern(n + 2, n), pattern(n + 3, n % 33)))
    return seen.digest()


def sha(name):
    seen = hashlib.blake2s()
    for n in LENGTHS:
        seen.update(hashlib.new(name, pattern(n, n)).digest())
    return seen.digest()


def raw(key):
    form = (serialization.Encoding.X962, serialization.PublicFormat.UncompressedPoint)
    return key.public_key().public_bytes(*form)


message = b"old-ipad-scale"
p256, p384 = ec.generate_private_key(ec.SECP256R1()), ec.generate_private_key(ec.SECP384R1())
rsa_key = rsa.generate_private_key(65537, 2048)
rsa_public = rsa_key.public_key().public_bytes(serialization.Encoding.DER, serialization.PublicFormat.PKCS1)
nine = bytes([9, *bytes(31)])  # RFC 7748, section 5.2, after one iteration
once = x25519.X25519PrivateKey.from_private_bytes(nine).exchange(x25519.X25519PublicKey.from_public_bytes(nine))
values = {
    "X25519": once,
    "CHACHA20_POLY1305": aead(ChaCha20Poly1305, 32),
    "AES_128_GCM": aead(AESGCM, 16),
    "AES_256_GCM": aead(AESGCM, 32),
    "SHA256": sha("sha256"),
    "SHA384": sha("sha384"),
    "SHA512": sha("sha512"),
    "MESSAGE": message,
    "P256_KEY": raw(p256),
    "P256_SIGNATURE": p256.sign(message, ec.ECDSA(hashes.SHA256())),
    "P384_KEY": raw(p384),
    "P384_SIGNATURE": p384.sign(message, ec.ECDSA(hashes.SHA384())),
    "RSA_KEY": rsa_public,
    "RSA_SIGNATURE": rsa_key.sign(message, padding.PKCS1v15(), hashes.SHA256()),
}
with open("src/vectors.rs", "w") as f:
    f.write("//! Made by vectors.py. Do not edit.\n")
    for name, value in values.items():
        f.write(f"\npub const {name}: &[u8{'; 32' if name == 'X25519' else ''}] = b\"{''.join(f'\\x{b:02x}' for b in value)}\";\n")
