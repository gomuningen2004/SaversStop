from datetime import date
from decimal import Decimal
from enum import Enum
from uuid import UUID

from pydantic import BaseModel, Field, field_validator

from models.transaction import TransactionType


class RecurrenceUnit(str, Enum):
    DAY = "day"
    WEEK = "week"
    MONTH = "month"
    YEAR = "year"


class RecurringTransactionCreate(BaseModel):
    reason: str = Field(..., min_length=1, max_length=255)
    type: TransactionType
    category_id: UUID | None = None
    account_id: UUID
    amount: Decimal = Field(..., gt=0)
    next_due_date: date
    interval_count: int = Field(default=1, ge=1, le=999)
    interval_unit: RecurrenceUnit = RecurrenceUnit.MONTH

    @field_validator("reason")
    @classmethod
    def validate_reason(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("Reason cannot be empty.")
        return value


class RecurringTransactionUpdate(BaseModel):
    reason: str | None = Field(default=None, min_length=1, max_length=255)
    type: TransactionType | None = None
    category_id: UUID | None = None
    account_id: UUID | None = None
    amount: Decimal | None = Field(default=None, gt=0)
    next_due_date: date | None = None
    interval_count: int | None = Field(default=None, ge=1, le=999)
    interval_unit: RecurrenceUnit | None = None

    @field_validator("reason")
    @classmethod
    def validate_reason(cls, value: str | None) -> str | None:
        if value is None:
            return None

        value = value.strip()
        if not value:
            raise ValueError("Reason cannot be empty.")
        return value


class RecordRecurringTransaction(BaseModel):
    expected_due_date: date
    transaction_date: date
    amount: Decimal = Field(..., gt=0)
