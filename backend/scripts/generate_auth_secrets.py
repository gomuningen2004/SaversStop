import getpass
import re
import secrets
import sys
from pathlib import Path

BACKEND_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(BACKEND_ROOT))

from services.auth import hash_password


def main():
    # username = input("Username (3-64 letters, numbers, '.', '_' or '-'): ").strip()
    # if not re.fullmatch(r"[A-Za-z0-9._-]{3,64}", username):
    #     raise SystemExit("Username must be 3-64 allowed characters.")

    # password = getpass.getpass("Password (at least 12 characters): ")
    # confirmation = getpass.getpass("Confirm password: ")
    # if len(password) < 12:
    #     raise SystemExit("Password must contain at least 12 characters.")
    # if password != confirmation:
    #     raise SystemExit("Passwords do not match.")

    print("\nAdd these values to the backend environment (Render and local .env):")
    print(f"APP_USERNAME={"asura_09"}")
    print(f"APP_PASSWORD_HASH={hash_password("Saketh@2050")}")
    print(f"APP_TOKEN_SECRET={secrets.token_urlsafe(48)}")


if __name__ == "__main__":
    main()
