from fastapi import APIRouter, Depends, Request, Response, status

from app.api.dependencies import (
    AppSettings,
    AuthUser,
    Db,
    DbPoolDep,
    MutationKey,
    SignedAccess,
    enforce_rate_limit_key,
    limit_login_requests,
    limit_refresh_requests,
    limit_register_requests,
    request_client_context,
)
from app.application import auth_service
from app.schemas.auth import (
    AuthSessionResponse,
    LoginRequest,
    LogoutRequest,
    OAuthLoginRequest,
    OAuthSessionResponse,
    RegisterRequest,
    TokenRefreshRequest,
    UpdateProfileRequest,
    UserProfileResponse,
)
from app.schemas.common import AuthProvider

router = APIRouter(prefix="/api/v1/auth", tags=["Auth"])


@router.post(
    "/register",
    status_code=status.HTTP_201_CREATED,
    operation_id="registerAccount",
    response_model=AuthSessionResponse,
    dependencies=[Depends(limit_register_requests)],
)
async def register_account_route(
    request: Request,
    body: RegisterRequest,
    pool: DbPoolDep,
    settings: AppSettings,
    mutation_key: MutationKey,
) -> AuthSessionResponse:
    return await auth_service.register_account(
        pool,
        settings=settings,
        request_body=body,
        mutation_key=mutation_key,
        client_context=request_client_context(request),
    )


@router.post(
    "/login",
    status_code=status.HTTP_200_OK,
    operation_id="loginAccount",
    response_model=AuthSessionResponse,
    dependencies=[Depends(limit_login_requests)],
)
async def login_account_route(
    request: Request,
    body: LoginRequest,
    pool: DbPoolDep,
    settings: AppSettings,
) -> AuthSessionResponse:
    await enforce_rate_limit_key(
        request,
        key=f"auth_login_email:{str(body.email).strip().lower()}",
        max_requests=settings.rate_limit_login_max,
        use_auth_limiter=True,
    )
    return await auth_service.login_account(
        pool,
        settings=settings,
        request_body=body,
        client_context=request_client_context(request),
    )


@router.post(
    "/oauth/{provider}",
    status_code=status.HTTP_200_OK,
    operation_id="oauthLogin",
    response_model=OAuthSessionResponse,
    dependencies=[Depends(limit_login_requests)],
)
async def oauth_login_route(
    provider: AuthProvider,
    request: Request,
    body: OAuthLoginRequest,
    pool: DbPoolDep,
    settings: AppSettings,
) -> OAuthSessionResponse:
    return await auth_service.oauth_login(
        pool,
        settings=settings,
        provider=provider,
        request_body=body,
        client_context=request_client_context(request),
    )


@router.post(
    "/refresh",
    status_code=status.HTTP_200_OK,
    operation_id="refreshAccessToken",
    response_model=AuthSessionResponse,
    dependencies=[Depends(limit_refresh_requests)],
)
async def refresh_access_token_route(
    request: Request,
    body: TokenRefreshRequest,
    conn: Db,
    settings: AppSettings,
) -> AuthSessionResponse:
    return await auth_service.refresh_access_token(
        conn,
        settings=settings,
        request_body=body,
        client_context=request_client_context(request),
    )


@router.post(
    "/logout",
    status_code=status.HTTP_204_NO_CONTENT,
    operation_id="logoutSession",
    response_class=Response,
)
async def logout_session_route(
    body: LogoutRequest,
    conn: Db,
    principal: AuthUser,
) -> Response:
    await auth_service.logout_session(conn, principal=principal, request_body=body)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get(
    "/me",
    status_code=status.HTTP_200_OK,
    operation_id="getCurrentUser",
    response_model=UserProfileResponse,
)
async def get_current_user_route(
    conn: Db,
    principal: AuthUser,
) -> UserProfileResponse:
    return await auth_service.get_current_user(conn, principal=principal)


@router.patch(
    "/me",
    status_code=status.HTTP_200_OK,
    operation_id="updateCurrentUser",
    response_model=UserProfileResponse,
)
async def update_current_user_route(
    body: UpdateProfileRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> UserProfileResponse:
    return await auth_service.update_current_user(
        conn,
        settings=settings,
        principal=principal,
        request_body=body,
        mutation_key=mutation_key,
    )


@router.delete(
    "/me",
    status_code=status.HTTP_204_NO_CONTENT,
    operation_id="deleteCurrentUser",
    response_class=Response,
)
async def delete_current_user_route(
    conn: Db,
    settings: AppSettings,
    access: SignedAccess,
    mutation_key: MutationKey,
) -> Response:
    await auth_service.delete_current_user(
        conn,
        settings=settings,
        principal=access.principal,
        mutation_key=mutation_key,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)
