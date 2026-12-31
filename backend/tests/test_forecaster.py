from datetime import date, timedelta

from app.services import forecaster


def test_coin_flip_when_history_is_short():
    history = [(date(2026, 1, 1) + timedelta(days=i), 100 + i) for i in range(10)]
    p, details = forecaster.market_base_rate(history)
    assert p == 0.5 and details["method"] == "coin flip"


def test_base_rate_with_enough_history():
    # Price rises every day for 120 days, so every 30-day window went up.
    history = [(date(2026, 1, 1) + timedelta(days=i), 100 + i) for i in range(120)]
    p, details = forecaster.market_base_rate(history)
    assert details["windows"] == details["ups"] == 90
    assert p == (90 + 1) / (90 + 2)  # Laplace keeps it below 100%


def test_week_id():
    assert forecaster.week_id(date(2026, 12, 31)) == "2026-W53"


def test_goal_chance():
    assert forecaster.goal_chance([500] * 3, 1000, 4) is None  # too little history
    assert forecaster.goal_chance([500] * 8, 0, 4) == 1.0
    sure = forecaster.goal_chance([500] * 8, 1000, 4, seed=1)
    hopeless = forecaster.goal_chance([100] * 8, 100000, 4, seed=1)
    assert sure == 1.0 and hopeless == 0.0
    mixed = forecaster.goal_chance([0, 0, 1000, 1000], 2000, 2, seed=7)
    assert 0.1 < mixed < 0.5  # needs both weeks to be 1000: about 25%
