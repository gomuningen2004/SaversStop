from uuid import UUID

from fastapi import APIRouter, HTTPException

from database.supabase import supabase
from models.recurring_transaction import (
    RecordRecurringTransaction,
    RecurringTransactionCreate,
    RecurringTransactionUpdate,
)

router = APIRouter(
    prefix="/api/recurring-transactions",
    tags=["Recurring Transactions"],
)

RECURRING_TRANSACTION_SELECT = """
    id,
    reason,
    type,
    category_id,
    account_id,
    amount,
    next_due_date,
    interval_count,
    interval_unit,
    created_at,
    updated_at
"""


@router.get("")
def get_recurring_transactions():
    try:
        response = (
            supabase.table("recurring_transactions")
            .select(RECURRING_TRANSACTION_SELECT)
            .order("next_due_date")
            .execute()
        )
        return {"recurring_transactions": response.data or []}
    except Exception as error:
        raise HTTPException(status_code=500, detail=str(error))


@router.post("")
def create_recurring_transaction(
    recurring_transaction: RecurringTransactionCreate,
):
    try:
        response = (
            supabase.table("recurring_transactions")
            .insert(recurring_transaction.model_dump(mode="json"))
            .select(RECURRING_TRANSACTION_SELECT)
            .execute()
        )
        if not response.data:
            raise HTTPException(
                status_code=500,
                detail="Failed to create recurring transaction.",
            )
        return {"recurring_transaction": response.data[0]}
    except HTTPException:
        raise
    except Exception as error:
        raise HTTPException(status_code=500, detail=str(error))


@router.patch("/{recurring_transaction_id}")
def update_recurring_transaction(
    recurring_transaction_id: UUID,
    recurring_transaction: RecurringTransactionUpdate,
):
    try:
        update_data = recurring_transaction.model_dump(
            mode="json",
            exclude_unset=True,
        )
        if not update_data:
            raise HTTPException(
                status_code=400,
                detail="No recurring transaction fields were provided.",
            )

        response = (
            supabase.table("recurring_transactions")
            .update(update_data)
            .eq("id", str(recurring_transaction_id))
            .select(RECURRING_TRANSACTION_SELECT)
            .execute()
        )
        if not response.data:
            raise HTTPException(
                status_code=404,
                detail="Recurring transaction not found.",
            )
        return {"recurring_transaction": response.data[0]}
    except HTTPException:
        raise
    except Exception as error:
        raise HTTPException(status_code=500, detail=str(error))


@router.delete("/{recurring_transaction_id}")
def delete_recurring_transaction(recurring_transaction_id: UUID):
    try:
        response = (
            supabase.table("recurring_transactions")
            .delete()
            .eq("id", str(recurring_transaction_id))
            .select("id")
            .execute()
        )
        if not response.data:
            raise HTTPException(
                status_code=404,
                detail="Recurring transaction not found.",
            )
        return {"deleted": True}
    except HTTPException:
        raise
    except Exception as error:
        raise HTTPException(status_code=500, detail=str(error))


@router.post("/{recurring_transaction_id}/record")
def record_recurring_transaction(
    recurring_transaction_id: UUID,
    transaction: RecordRecurringTransaction,
):
    try:
        response = supabase.rpc(
            "record_recurring_transaction",
            {
                "p_recurring_transaction_id": str(recurring_transaction_id),
                "p_expected_due_date": transaction.expected_due_date.isoformat(),
                "p_transaction_date": transaction.transaction_date.isoformat(),
                "p_amount": str(transaction.amount),
            },
        ).execute()
        if not response.data:
            raise HTTPException(
                status_code=500,
                detail="Failed to record recurring transaction.",
            )
        return {"transaction": response.data[0]}
    except HTTPException:
        raise
    except Exception as error:
        raise HTTPException(status_code=500, detail=str(error))
