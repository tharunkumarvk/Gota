from datetime import date

from app.services.ledger import Ledger
from app.services.scoring import build_scorecard, trust_level


def test_trust_levels():
    assert trust_level(10, 0.2) == "Practice"   # too few
    assert trust_level(50, -0.1) == "Practice"  # worse than coin flip
    assert trust_level(50, 0.1) == "Watching"
    assert trust_level(150, 0.1) == "Proven"


def test_scorecard_numbers(tmp_path):
    ledger = Ledger(tmp_path / "l.jsonl")
    ledger.add_forecast("a", "Q", 0.8, date(2027, 1, 1), "market", {}, "t")
    ledger.add_forecast("b", "Q", 0.8, date(2027, 1, 1), "market", {}, "t")
    ledger.add_forecast("c", "Q", 0.5, date(2027, 1, 1), "rates", {}, "t")
    ledger.add_grade("a", 1, {})  # (0.2)^2 = 0.04
    ledger.add_grade("b", 0, {})  # (0.8)^2 = 0.64
    card = build_scorecard(ledger.entries(), ledger_ok=True)
    market = next(l for l in card.lines if l.forecast_type == "market")
    assert market.graded == 2
    assert market.brier == 0.34
    assert market.hit_rate == 0.5
    assert market.skill < 0  # worse than always saying 50%
    rates = next(l for l in card.lines if l.forecast_type == "rates")
    assert rates.graded == 0 and rates.trust_level == "Practice"
