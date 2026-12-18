import sys
import unittest
from pathlib import Path
from uuid import uuid4

from pydantic import ValidationError

BACKEND_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(BACKEND_ROOT))

from models.recurring_transaction import (
    RecordRecurringTransaction,
    RecurrenceUnit,
    RecurringTransactionCreate,
)


class RecurringTransactionModelTests(unittest.TestCase):
    def test_accepts_custom_recurrence_interval(self):
        recurring_transaction = RecurringTransactionCreate.model_validate(
            {
                "reason": "Internet",
                "type": "sent",
                "account_id": str(uuid4()),
                "amount": "799.50",
                "next_due_date": "2026-12-20",
                "interval_count": 2,
                "interval_unit": "week",
            }
        )

        self.assertEqual(recurring_transaction.interval_count, 2)
        self.assertEqual(recurring_transaction.interval_unit, RecurrenceUnit.WEEK)

    def test_rejects_non_positive_amount_and_empty_reason(self):
        with self.assertRaises(ValidationError):
            RecurringTransactionCreate.model_validate(
                {
                    "reason": "Internet",
                    "type": "sent",
                    "account_id": str(uuid4()),
                    "amount": "0",
                    "next_due_date": "2026-12-20",
                }
            )

        with self.assertRaises(ValidationError):
            RecurringTransactionCreate.model_validate(
                {
                    "reason": "   ",
                    "type": "received",
                    "account_id": str(uuid4()),
                    "amount": "1000",
                    "next_due_date": "2026-12-20",
                }
            )

    def test_record_request_requires_expected_due_date(self):
        record = RecordRecurringTransaction.model_validate(
            {
                "expected_due_date": "2026-12-20",
                "transaction_date": "2026-12-21",
                "amount": "820.00",
            }
        )
        self.assertEqual(record.expected_due_date.isoformat(), "2026-12-20")

        with self.assertRaises(ValidationError):
            RecordRecurringTransaction.model_validate(
                {"transaction_date": "2026-12-21", "amount": "820.00"}
            )


if __name__ == "__main__":
    unittest.main()
