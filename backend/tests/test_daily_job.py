from datetime import date, timedelta

from app.services import amfi, news
from app.services.ledger import Ledger
from app.services import store
from jobs import daily_job
from tests.conftest import SAMPLE_NAV, SAMPLE_RSS


def nav_text_for(day: date, nav: float) -> str:
    return SAMPLE_NAV.replace("152.1234;31-Dec-2026", f"{nav};{day.strftime('%d-%b-%Y')}")


def test_full_run_makes_a_forecast_and_later_grades_it(monkeypatch):
    monkeypatch.setattr(news, "fetch_feed", lambda url, timeout=30: SAMPLE_RSS)

    start = date(2026, 12, 31)
    monkeypatch.setattr(amfi, "fetch_nav_text", lambda timeout=30: nav_text_for(start, 150.0))
    report = daily_job.run(use_ai=False, today=start)
    assert report["steps"]["new_forecast"] == "market_30d_up-2026-W53"
    assert report["steps"]["new_news_cards"] == 2  # repo + caution; auction skipped

    # Running again the same week adds nothing new.
    report = daily_job.run(use_ai=False, today=start)
    assert report["steps"]["new_forecast"] is None
    assert report["steps"]["new_news_cards"] == 0

    # 31 days later the price is higher, so the forecast is graded "happened".
    later = start + timedelta(days=31)
    monkeypatch.setattr(amfi, "fetch_nav_text", lambda timeout=30: nav_text_for(later, 160.0))
    report = daily_job.run(use_ai=False, today=later)
    assert report["steps"]["graded"] == ["market_30d_up-2026-W53"]

    ledger = Ledger(store.path("ledger.jsonl"))
    assert ledger.verify() == (True, None)
    grade = [e for e in ledger.entries() if e.kind == "grade"][0]
    assert grade.outcome == 1
    assert store.read_json("scorecard.json", {})["lines"][0]["graded"] == 1
