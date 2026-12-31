"""
news.py (router) - the beginner money news cards.

GET /news                    newest cards first
GET /news?topic=rates        only one topic
GET /news?limit=5            at most 5 cards (the app shows 5 a day)

The cards are made by the daily job (jobs/daily_job.py), not here, so a
burst of players never triggers a burst of AI calls.
"""

from typing import Optional

from fastapi import APIRouter, Query

from app.models import NewsCard
from app.services import store

router = APIRouter(tags=["news"])


@router.get("/news", response_model=list[NewsCard])
def list_news(topic: Optional[str] = None, limit: int = Query(default=5, ge=1, le=50)):
    cards = [NewsCard(**c) for c in store.read_json("news_cards.json", [])]
    if topic:
        cards = [c for c in cards if c.topic == topic]
    return cards[:limit]
