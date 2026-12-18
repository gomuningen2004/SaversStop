import base64
import hashlib
import hmac
import json
import os
import secrets
import time
from dataclasses import dataclass

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

PASSWORD_HASH_ITERATIONS = 600_000
ACCESS_TOKEN_LIFETIME_SECONDS = 12 * 60 * 60
bearer_scheme = HTTPBearer(auto_error=False)


@dataclass(frozen=True)
class AuthSettings:
    username: str
    password_hash: str
    token_secret: str


def get_auth_settings() -> AuthSettings:
    username = os.getenv("APP_USERNAME")
    password_hash = os.getenv("APP_PASSWORD_HASH")
    token_secret = os.getenv("APP_TOKEN_SECRET")
    if not username or not password_hash or not token_secret:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Backend authentication is not configured.",
        )
    if len(token_secret) < 32:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="APP_TOKEN_SECRET must contain at least 32 characters.",
        )
    return AuthSettings(username, password_hash, token_secret)


def _encode_base64(value: bytes) -> str:
    return base64.urlsafe_b64encode(value).decode("ascii").rstrip("=")


def _decode_base64(value: str) -> bytes:
    return base64.urlsafe_b64decode(value + "=" * (-len(value) % 4))


def hash_password(password: str) -> str:
    salt = secrets.token_bytes(16)
    derived_key = hashlib.pbkdf2_hmac(
        "sha256",
        password.encode("utf-8"),
        salt,
        PASSWORD_HASH_ITERATIONS,
    )
    return (
        f"pbkdf2_sha256${PASSWORD_HASH_ITERATIONS}"
        f"${_encode_base64(salt)}${_encode_base64(derived_key)}"
    )


def verify_password(password: str, stored_hash: str) -> bool:
    try:
        scheme, iterations_value, salt_value, expected_value = stored_hash.split(
            "$",
            3,
        )
        iterations = int(iterations_value)
        if scheme != "pbkdf2_sha256" or not 100_000 <= iterations <= 1_000_000:
            raise ValueError("Unsupported password hash configuration.")
        expected = _decode_base64(expected_value)
        actual = hashlib.pbkdf2_hmac(
            "sha256",
            password.encode("utf-8"),
            _decode_base64(salt_value),
            iterations,
        )
    except (ValueError, TypeError) as error:
        raise ValueError("Invalid password hash configuration.") from error
    return hmac.compare_digest(actual, expected)


def verify_credentials(username: str, password: str, settings: AuthSettings) -> bool:
    username_matches = hmac.compare_digest(
        username.encode("utf-8"),
        settings.username.encode("utf-8"),
    )
    password_matches = verify_password(password, settings.password_hash)
    return username_matches and password_matches


def create_access_token(username: str, token_secret: str) -> str:
    now = int(time.time())
    header = _encode_base64(
        json.dumps({"alg": "HS256", "typ": "JWT"}, separators=(",", ":")).encode()
    )
    payload = _encode_base64(
        json.dumps(
            {
                "sub": username,
                "iat": now,
                "exp": now + ACCESS_TOKEN_LIFETIME_SECONDS,
            },
            separators=(",", ":"),
        ).encode()
    )
    unsigned_token = f"{header}.{payload}"
    signature = hmac.new(
        token_secret.encode("utf-8"),
        unsigned_token.encode("ascii"),
        hashlib.sha256,
    ).digest()
    return f"{unsigned_token}.{_encode_base64(signature)}"


def get_token_subject(token: str, token_secret: str, username: str) -> str | None:
    try:
        header_value, payload_value, signature_value = token.split(".")
        unsigned_token = f"{header_value}.{payload_value}"
        expected_signature = hmac.new(
            token_secret.encode("utf-8"),
            unsigned_token.encode("ascii"),
            hashlib.sha256,
        ).digest()
        if not hmac.compare_digest(
            expected_signature,
            _decode_base64(signature_value),
        ):
            return None

        header = json.loads(_decode_base64(header_value))
        payload = json.loads(_decode_base64(payload_value))
        if (
            not isinstance(header, dict)
            or not isinstance(payload, dict)
            or header.get("alg") != "HS256"
            or payload.get("sub") != username
            or not isinstance(payload.get("exp"), int)
            or payload["exp"] <= int(time.time())
        ):
            return None
        return username
    except (ValueError, TypeError, json.JSONDecodeError):
        return None


def require_authenticated_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
) -> str:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication required.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    settings = get_auth_settings()
    username = get_token_subject(
        credentials.credentials,
        settings.token_secret,
        settings.username,
    )
    if username is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired access token.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return username
