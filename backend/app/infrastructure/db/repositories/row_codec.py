from datetime import date, datetime
from ipaddress import IPv4Address, IPv6Address
from typing import cast
from uuid import UUID

import asyncpg


def req_uuid(record: asyncpg.Record, field: str) -> UUID:
    value: object = record[field]
    if not isinstance(value, UUID):
        raise TypeError(f"Expected UUID for column '{field}'")
    return value


def opt_uuid(record: asyncpg.Record, field: str) -> UUID | None:
    value: object = record[field]
    if value is None:
        return None
    if not isinstance(value, UUID):
        raise TypeError(f"Expected UUID or None for column '{field}'")
    return value


def req_str(record: asyncpg.Record, field: str) -> str:
    value: object = record[field]
    if not isinstance(value, str):
        raise TypeError(f"Expected str for column '{field}'")
    return value


def opt_str(record: asyncpg.Record, field: str) -> str | None:
    value: object = record[field]
    if value is None:
        return None
    if not isinstance(value, str):
        raise TypeError(f"Expected str or None for column '{field}'")
    return value


def opt_inet_str(record: asyncpg.Record, field: str) -> str | None:
    value: object = record[field]
    if value is None:
        return None
    if isinstance(value, (str, IPv4Address, IPv6Address)):
        return str(value)
    raise TypeError(f"Expected INET or None for column '{field}'")


def req_int(record: asyncpg.Record, field: str) -> int:
    value: object = record[field]
    if isinstance(value, bool) or not isinstance(value, int):
        raise TypeError(f"Expected int for column '{field}'")
    return value


def opt_int(record: asyncpg.Record, field: str) -> int | None:
    value: object = record[field]
    if value is None:
        return None
    if isinstance(value, bool) or not isinstance(value, int):
        raise TypeError(f"Expected int or None for column '{field}'")
    return value


def req_float(record: asyncpg.Record, field: str) -> float:
    value: object = record[field]
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise TypeError(f"Expected float for column '{field}'")
    return float(value)


def req_bool(record: asyncpg.Record, field: str) -> bool:
    value: object = record[field]
    if not isinstance(value, bool):
        raise TypeError(f"Expected bool for column '{field}'")
    return value


def req_datetime(record: asyncpg.Record, field: str) -> datetime:
    value: object = record[field]
    if not isinstance(value, datetime):
        raise TypeError(f"Expected datetime for column '{field}'")
    return value


def opt_datetime(record: asyncpg.Record, field: str) -> datetime | None:
    value: object = record[field]
    if value is None:
        return None
    if not isinstance(value, datetime):
        raise TypeError(f"Expected datetime or None for column '{field}'")
    return value


def opt_date(record: asyncpg.Record, field: str) -> date | None:
    value: object = record[field]
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.date()
    if not isinstance(value, date):
        raise TypeError(f"Expected date or None for column '{field}'")
    return value


def req_str_tuple(record: asyncpg.Record, field: str) -> tuple[str, ...]:
    value: object = record[field]
    if not isinstance(value, list):
        raise TypeError(f"Expected JSON array of strings for column '{field}'")
    raw_items = cast("list[object]", value)
    items: list[str] = []
    for item in raw_items:
        if not isinstance(item, str):
            raise TypeError(f"Expected string element in column '{field}'")
        items.append(item)
    return tuple(items)


def req_json_object_tuple(record: asyncpg.Record, field: str) -> tuple[dict[str, object], ...]:
    value: object = record[field]
    if not isinstance(value, list):
        raise TypeError(f"Expected JSON array of objects for column '{field}'")
    raw_items = cast("list[object]", value)
    items: list[dict[str, object]] = []
    for item in raw_items:
        if not isinstance(item, dict):
            raise TypeError(f"Expected JSON object element in column '{field}'")
        raw_map = cast("dict[object, object]", item)
        items.append({str(k): v for k, v in raw_map.items()})
    return tuple(items)


def opt_json_object_tuple(
    record: asyncpg.Record,
    field: str,
) -> tuple[dict[str, object], ...] | None:
    value: object = record[field]
    if value is None:
        return None
    if not isinstance(value, list):
        raise TypeError(f"Expected JSON array of objects or None for column '{field}'")
    raw_items = cast("list[object]", value)
    items: list[dict[str, object]] = []
    for item in raw_items:
        if not isinstance(item, dict):
            raise TypeError(f"Expected JSON object element in column '{field}'")
        raw_map = cast("dict[object, object]", item)
        items.append({str(k): v for k, v in raw_map.items()})
    return tuple(items)


def req_json_dict(record: asyncpg.Record, field: str) -> dict[str, object]:
    value: object = record[field]
    if not isinstance(value, dict):
        raise TypeError(f"Expected JSON object for column '{field}'")
    raw_map = cast("dict[object, object]", value)
    return {str(k): v for k, v in raw_map.items()}


def opt_str_tuple(record: asyncpg.Record, field: str) -> tuple[str, ...] | None:
    value: object = record[field]
    if value is None:
        return None
    return req_str_tuple(record, field)
