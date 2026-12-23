from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.common import (
    EconomyOperationType,
    LeagueTier,
    LeagueZone,
    QuestActionType,
    SubscriptionTier,
)


class EconomyBalanceResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    gems: int = Field(ge=0)
    total_xp: int = Field(ge=0)
    daily_xp_earned: int = Field(ge=0)
    daily_goal_xp: int = Field(ge=1)
    hearts: int = Field(ge=0, le=5)
    last_heart_regen_at: datetime | None
    current_streak: int = Field(ge=0)
    longest_streak: int = Field(ge=0)
    streak_freezes: int = Field(ge=0, le=2)
    subscription_tier: SubscriptionTier


class EconomyLedgerEntryResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    user_id: UUID
    idempotency_key: UUID
    operation_type: EconomyOperationType
    gems_delta: int
    xp_delta: int
    streak_freezes_delta: int
    reference_entity_type: str | None
    reference_entity_id: UUID | None
    source_device_id: str | None
    created_at: datetime


class EconomyLedgerListResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    entries: list[EconomyLedgerEntryResponse]
    total: int = Field(ge=0)


class HeartRegenRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    client_timestamp: datetime | None = None


class HeartRegenResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    hearts: int = Field(ge=0, le=5)
    hearts_restored: int = Field(ge=0, le=5)
    last_heart_regen_at: datetime | None
    next_heart_in_seconds: int | None = Field(ge=0)


class ShopPurchaseResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    ledger_entry: EconomyLedgerEntryResponse
    balance: EconomyBalanceResponse


class QuestItemResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    id: UUID
    action_type: QuestActionType
    target_amount: int = Field(ge=1)
    current_amount: int = Field(ge=0)
    reward_gems: int = Field(ge=0)
    is_completed: bool
    reward_claimed: bool
    expires_at: datetime


class QuestListResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    quests: list[QuestItemResponse]


class ClaimQuestResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    quest: QuestItemResponse
    ledger_entry: EconomyLedgerEntryResponse
    balance: EconomyBalanceResponse


class LeagueParticipantItem(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    user_id: UUID
    display_name: str
    weekly_xp: int = Field(ge=0)
    rank: int = Field(ge=1, le=30)
    zone: LeagueZone
    last_activity_at: datetime


class LeagueLeaderboardResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    league_id: UUID
    tier: LeagueTier
    promotion_xp_threshold: int = Field(ge=0)
    relegation_xp_threshold: int = Field(ge=0)
    cycle_ends_at: datetime
    participants: list[LeagueParticipantItem]
