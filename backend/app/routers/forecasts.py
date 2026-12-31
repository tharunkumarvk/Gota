"""
forecasts.py (router) - the public prediction ledger and its scorecard.

GET /ledger           every entry, oldest first
GET /ledger/verify    re-checks every fingerprint right now
GET /scorecard        hit rate, Brier score and trust level per forecast type
"""

from fastapi import APIRouter

from app.models import LedgerEntry, Scorecard
from app.services import scoring, store
from app.services.ledger import Ledger

router = APIRouter(tags=["forecasts"])


def _ledger() -> Ledger:
    return Ledger(store.path("ledger.jsonl"))


@router.get("/ledger", response_model=list[LedgerEntry])
def get_ledger():
    return _ledger().entries()


@router.get("/ledger/verify")
def verify_ledger():
    ok, broken_at = _ledger().verify()
    return {"ok": ok, "first_changed_entry": broken_at}


@router.get("/scorecard", response_model=Scorecard)
def get_scorecard():
    ledger = _ledger()
    ok, _ = ledger.verify()
    return scoring.build_scorecard(ledger.entries(), ledger_ok=ok)
