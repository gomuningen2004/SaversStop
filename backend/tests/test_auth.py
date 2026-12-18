import importlib
import sys
import unittest
from pathlib import Path
from types import ModuleType
from unittest.mock import patch

BACKEND_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(BACKEND_ROOT))

from services.auth import (
    AuthSettings,
    create_access_token,
    get_token_subject,
    hash_password,
    verify_credentials,
    verify_password,
)


class AuthTests(unittest.TestCase):
    def setUp(self):
        self.settings = AuthSettings(
            username="myuser",
            password_hash=hash_password("a-long-test-password"),
            token_secret="test-token-secret-that-is-at-least-32-chars",
        )

    def test_password_hash_verifies_without_storing_plaintext(self):
        self.assertNotIn("a-long-test-password", self.settings.password_hash)
        self.assertTrue(
            verify_password("a-long-test-password", self.settings.password_hash)
        )
        self.assertFalse(
            verify_password("incorrect-password", self.settings.password_hash)
        )

    def test_credentials_require_username_and_password(self):
        self.assertTrue(
            verify_credentials("myuser", "a-long-test-password", self.settings)
        )
        self.assertFalse(
            verify_credentials("otheruser", "a-long-test-password", self.settings)
        )

    def test_access_token_rejects_tampering_and_expiration(self):
        token = create_access_token("myuser", self.settings.token_secret)
        self.assertEqual(
            get_token_subject(token, self.settings.token_secret, "myuser"),
            "myuser",
        )
        self.assertIsNone(
            get_token_subject(token + "x", self.settings.token_secret, "myuser")
        )

        with patch("services.auth.time.time", return_value=2_000_000_000):
            self.assertIsNone(
                get_token_subject(token, self.settings.token_secret, "myuser")
            )

    def test_api_data_routes_require_authentication(self):
        supabase_stub = ModuleType("database.supabase")
        supabase_stub.supabase = None
        with patch.dict(sys.modules, {"database.supabase": supabase_stub}):
            app = importlib.import_module("main").app

        paths = app.openapi()["paths"]
        self.assertIn("security", paths["/api/accounts"]["get"])
        self.assertNotIn("security", paths["/api/auth/login"]["post"])


if __name__ == "__main__":
    unittest.main()
