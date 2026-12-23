import asyncio
import secrets
from collections.abc import Awaitable, Callable
from functools import wraps
from typing import overload

import asyncpg


@overload
def retry_deadlock[**P, T](
    func: Callable[P, Awaitable[T]],
) -> Callable[P, Awaitable[T]]: ...


@overload
def retry_deadlock[**P, T](
    func: None = None,
    *,
    max_attempts: int = 3,
    base_delay_seconds: float = 0.05,
) -> Callable[[Callable[P, Awaitable[T]]], Callable[P, Awaitable[T]]]: ...


def retry_deadlock[**P, T](
    func: Callable[P, Awaitable[T]] | None = None,
    *,
    max_attempts: int = 3,
    base_delay_seconds: float = 0.05,
) -> Callable[P, Awaitable[T]] | Callable[[Callable[P, Awaitable[T]]], Callable[P, Awaitable[T]]]:
    if max_attempts < 1:
        raise ValueError("max_attempts must be at least 1")

    def decorator(target: Callable[P, Awaitable[T]]) -> Callable[P, Awaitable[T]]:
        @wraps(target)
        async def wrapper(*args: P.args, **kwargs: P.kwargs) -> T:
            attempt = 0
            while True:
                attempt += 1
                try:
                    return await target(*args, **kwargs)
                except asyncpg.DeadlockDetectedError, asyncpg.SerializationError:
                    if attempt >= max_attempts:
                        raise
                    jitter = secrets.randbelow(25) / 1000.0
                    delay = base_delay_seconds * (2 ** (attempt - 1)) + jitter
                    await asyncio.sleep(delay)

        return wrapper

    if func is not None:
        return decorator(func)
    return decorator
