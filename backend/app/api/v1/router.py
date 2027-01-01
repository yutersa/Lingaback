from fastapi import FastAPI

from app.api.v1 import (
    auth_routes,
    economy_routes,
    feedback_routes,
    lesson_routes,
    notification_routes,
    placement_routes,
    reading_routes,
    sync_routes,
    vocab_routes,
)


def register_v1_routes(app: FastAPI) -> None:
    app.include_router(auth_routes.router)
    app.include_router(vocab_routes.router)
    app.include_router(placement_routes.router)
    app.include_router(lesson_routes.router)
    app.include_router(economy_routes.router)
    app.include_router(reading_routes.router)
    app.include_router(sync_routes.router)
    app.include_router(notification_routes.router)
    app.include_router(feedback_routes.router)
