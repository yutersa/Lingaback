import asyncio
import time
from collections import OrderedDict, deque


class SlidingWindowRateLimiter:
    def __init__(self, *, max_keys: int = 10_000) -> None:
        if max_keys < 1:
            raise ValueError("max_keys must be at least 1")
        self._max_keys = max_keys
        self._buckets: OrderedDict[str, tuple[deque[float], float]] = OrderedDict()
        self._lock = asyncio.Lock()

    def _evict_stale(self, now: float) -> None:
        stale_keys: list[str] = []
        for bucket_key, (timestamps, expires_at) in self._buckets.items():
            if expires_at <= now or not timestamps:
                stale_keys.append(bucket_key)
            else:
                break
        for bucket_key in stale_keys:
            self._buckets.pop(bucket_key, None)

    async def allow(self, *, key: str, max_requests: int, window_seconds: int) -> bool:
        now = time.monotonic()
        cutoff = now - float(window_seconds)
        expires_at = now + float(window_seconds)
        async with self._lock:
            self._evict_stale(now)
            entry = self._buckets.get(key)
            if entry is None:
                while len(self._buckets) >= self._max_keys:
                    self._buckets.popitem(last=False)
                bucket: deque[float] = deque()
            else:
                bucket = entry[0]
            while bucket and bucket[0] <= cutoff:
                bucket.popleft()
            if len(bucket) >= max_requests:
                self._buckets[key] = (bucket, expires_at)
                self._buckets.move_to_end(key)
                return False
            bucket.append(now)
            self._buckets[key] = (bucket, expires_at)
            self._buckets.move_to_end(key)
            return True

    async def clear(self) -> None:
        async with self._lock:
            self._buckets.clear()

    @property
    def key_count(self) -> int:
        return len(self._buckets)
