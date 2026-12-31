"""
market.py (router) - mutual fund prices from AMFI's free daily file.

GET /market/history         the saved daily NAVs of our "market" index fund
GET /market/search?q=...    find funds by name, with today's NAV

The search downloads AMFI's file at most once every 6 hours and keeps it in
memory (a "cache"), so we stay polite to AMFI and answers are fast.
"""

import time

from fastapi import APIRouter, HTTPException, Query

from app.models import NavRecord
from app.services import amfi, store

router = APIRouter(prefix="/market", tags=["market"])

CACHE_SECONDS = 6 * 60 * 60
_cache = {"loaded_at": 0.0, "records": []}


def _records() -> list[NavRecord]:
    if time.time() - _cache["loaded_at"] > CACHE_SECONDS or not _cache["records"]:
        try:
            _cache["records"] = amfi.parse_nav_text(amfi.fetch_nav_text())
            _cache["loaded_at"] = time.time()
        except Exception:
            if not _cache["records"]:
                # 503 = "service unavailable": honest, and the app can retry later.
                raise HTTPException(status_code=503, detail="AMFI data is not reachable right now")
    return _cache["records"]


@router.get("/history")
def market_history():
    return store.read_json("market_history.json", {"scheme": None, "points": []})


@router.get("/search", response_model=list[NavRecord])
def search_funds(q: str = Query(min_length=3, description="Part of the fund's name")):
    words = q.lower().split()
    matches = [r for r in _records() if all(w in r.scheme_name.lower() for w in words)]
    return matches[:25]
