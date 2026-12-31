"""
daily_job.py - the "agent loop" that runs once a day for free on GitHub Actions.

Run it yourself from the backend/ folder:

    python -m jobs.daily_job            # everything
    python -m jobs.daily_job --no-ai    # skip AI summaries (no keys needed)
    python -m jobs.daily_job --news-only

Each run follows the same five steps an agent does:

    1. SENSE   - fetch today's NAVs from AMFI and the official news feeds
    2. CHECK   - grade any forecasts whose due date has arrived
    3. DECIDE  - make this week's market forecast with plain statistics
    4. ACT     - write news cards, the ledger and the scorecard to public-data/
    5. LEARN   - the scorecard decides each forecast type's trust level, so
                 only methods that keep beating the coin flip earn trust

Every step catches its own errors and writes them to job_report.json,
so one broken source never stops the rest.
"""

import argparse
import sys
from datetime import date, datetime, timedelta, timezone

from app import config
from app.services import amfi, forecaster, news, scoring, store
from app.services.ledger import Ledger

MARKET_TYPE = "market_30d_up"
MAX_SAVED_CARDS = 60


# ---------------------------------------------------------------- step 1: sense


def update_market_history(nav_text: str) -> dict:
    """Add today's NAV of the market index fund to market_history.json."""
    records = amfi.parse_nav_text(nav_text)
    fund = amfi.find_scheme(records, config.MARKET_PROXY_NAME_WORDS)
    if fund is None:
        raise RuntimeError("Could not find the Nifty 50 index fund in AMFI's file")

    history = store.read_json("market_history.json", {"scheme": None, "points": []})
    history["scheme"] = {"code": fund.scheme_code, "name": fund.scheme_name}
    known_dates = {p["date"] for p in history["points"]}
    if fund.nav_date.isoformat() not in known_dates:
        history["points"].append({"date": fund.nav_date.isoformat(), "nav": fund.nav})
        history["points"].sort(key=lambda p: p["date"])
    store.write_json("market_history.json", history)
    return history


def _history_pairs(history: dict) -> list[tuple[date, float]]:
    return [(date.fromisoformat(p["date"]), p["nav"]) for p in history["points"]]


# ---------------------------------------------------------------- step 2: check


def grade_due_forecasts(ledger: Ledger, history: dict, today: date) -> list[str]:
    """Grade every due market forecast we have the data for."""
    graded = []
    pairs = _history_pairs(history)
    for forecast in ledger.due_ungraded(today):
        if forecast.forecast_type != MARKET_TYPE:
            continue
        # The first saved price on or after the due date is the answer.
        later = [(d, nav) for d, nav in pairs if d >= forecast.due_date]
        if not later:
            continue  # data not in yet; try again tomorrow
        answer_date, answer_nav = later[0]
        start_nav = forecast.inputs["start_nav"]
        outcome = 1 if answer_nav > start_nav else 0
        ledger.add_grade(
            forecast.forecast_id,
            outcome,
            evidence={
                "start_nav": start_nav,
                "answer_date": answer_date.isoformat(),
                "answer_nav": answer_nav,
                "source": "AMFI daily NAV",
            },
        )
        graded.append(forecast.forecast_id)
    return graded


# ---------------------------------------------------------------- step 3: decide


def make_weekly_forecast(ledger: Ledger, history: dict, today: date):
    """One market forecast per week. Returns the new entry, or None."""
    if not history["points"]:
        return None
    forecast_id = f"{MARKET_TYPE}-{forecaster.week_id(today)}"
    if ledger.find_forecast(forecast_id):
        return None  # already made this week

    latest = history["points"][-1]
    probability, details = forecaster.market_base_rate(_history_pairs(history))
    scheme = history["scheme"]["name"]
    due = today + timedelta(days=forecaster.HORIZON_DAYS)
    return ledger.add_forecast(
        forecast_id=forecast_id,
        question=f"Will '{scheme}' have a higher NAV on or after {due.isoformat()} than {latest['nav']} on {latest['date']}?",
        probability=probability,
        due_date=due,
        forecast_type=MARKET_TYPE,
        inputs={"start_nav": latest["nav"], "start_date": latest["date"], **details},
        method=details["method"],
    )


# ---------------------------------------------------------------- step 4: act


def update_news(use_ai: bool) -> tuple[int, list[str]]:
    """Fetch new cards and merge them with the saved ones (newest first)."""
    new_cards, problems = news.collect_cards(use_ai=use_ai)
    saved = store.read_json("news_cards.json", [])
    known = {c["id"] for c in saved}
    fresh = [c.model_dump(mode="json") for c in new_cards if c.id not in known]
    merged = (fresh + saved)[:MAX_SAVED_CARDS]
    store.write_json("news_cards.json", merged)
    return len(fresh), problems


def update_scorecard(ledger: Ledger) -> None:
    ok, _ = ledger.verify()
    card = scoring.build_scorecard(ledger.entries(), ledger_ok=ok)
    store.write_json("scorecard.json", card.model_dump(mode="json"))


# ---------------------------------------------------------------- run it all


def run(use_ai: bool = True, news_only: bool = False, today: date | None = None) -> dict:
    today = today or datetime.now(timezone.utc).date()
    report = {"ran_at": datetime.now(timezone.utc).isoformat(), "steps": {}, "problems": []}
    ledger = Ledger(store.path("ledger.jsonl"))

    if not news_only:
        try:
            history = update_market_history(amfi.fetch_nav_text())
            report["steps"]["market_points"] = len(history["points"])
            report["steps"]["graded"] = grade_due_forecasts(ledger, history, today)
            new = make_weekly_forecast(ledger, history, today)
            report["steps"]["new_forecast"] = new.forecast_id if new else None
        except Exception as error:
            report["problems"].append(f"market step failed: {error}")

    try:
        count, problems = update_news(use_ai)
        report["steps"]["new_news_cards"] = count
        report["problems"].extend(problems)
    except Exception as error:
        report["problems"].append(f"news step failed: {error}")

    update_scorecard(ledger)
    store.write_json("job_report.json", report)
    return report


def main() -> int:
    parser = argparse.ArgumentParser(description=f"{config.APP_NAME} daily job")
    parser.add_argument("--no-ai", action="store_true", help="skip AI news summaries")
    parser.add_argument("--news-only", action="store_true", help="only refresh news cards")
    args = parser.parse_args()
    report = run(use_ai=not args.no_ai, news_only=args.news_only)
    print(report)
    # A ledger that fails its check is serious: make the job fail loudly.
    ok, broken_at = Ledger(store.path("ledger.jsonl")).verify()
    if not ok:
        print(f"LEDGER CHECK FAILED at entry {broken_at}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
