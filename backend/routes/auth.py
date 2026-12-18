from fastapi import APIRouter, Depends, HTTPException, status

from models.auth import LoginRequest, LoginResponse
from services.auth import (
    ACCESS_TOKEN_LIFETIME_SECONDS,
    create_access_token,
    get_auth_settings,
    require_authenticated_user,
    verify_credentials,
)

router = APIRouter(prefix="/api/auth", tags=["Authentication"])


@router.post("/login", response_model=LoginResponse)
def login(credentials: LoginRequest):
    settings = get_auth_settings()
    try:
        is_valid = verify_credentials(
            credentials.username,
            credentials.password,
            settings,
        )
    except ValueError as error:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=str(error),
        ) from error

    if not is_valid:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid username or password.",
        )

    return LoginResponse(
        access_token=create_access_token(
            settings.username,
            settings.token_secret,
        ),
        expires_in=ACCESS_TOKEN_LIFETIME_SECONDS,
    )


@router.get("/me")
def get_current_user(
    username: str = Depends(require_authenticated_user),
):
    return {"username": username}
