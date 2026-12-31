"""
forecaster.py - simple, honest statistics. No AI here on purpose.

Two kinds of forecast:

1. Market forecast (made by the daily job, saved in the public ledger)
   Question: "Will the Nifty 50 index fund's NAV be higher 30 days from now?"
   Method: look at our own saved price history and count how often the
   price was higher 30 days later. That fraction is the "base rate".
   We nudge it toward 50% when we have little history (explained below).
   We make ONE such forecast per week, because forecasts made on back-to-back
   days overlap almost completely and would inflate the count.

2. Goal forecast (the same maths runs inside the phone app, in Dart)
   Question: "What is my chance of reaching my dream by its date?"
   Method: replay the player's own past weekly savings thousands of times
   in random order (a "bootstrap simulation") and count how often they
   reach the target. It never leaves the phone; this Python version exists
   so you can learn the idea and test it.
"""

import random
from datetime import date, timedelta
from typing import Optional

HORIZON_DAYS = 30
MIN_WINDOWS = 20  # below this, we admit we don't know and say 50%


def market_base_rate(history: list[tuple[date, float]], horizon_days: int = HORIZON_DAYS):
    """Return (probability, details) that the price is higher after `horizon_days`.

    history: list of (date, nav) pairs, any order.

    Laplace's rule, (ups + 1) / (windows + 2), keeps the answer away from
    0% and 100% when there is little data. With 3 ups out of 3 it says 80%,
    not a reckless 100%. With lots of data it is almost the plain fraction.
    """
    points = sorted(history)
    ups = 0
    windows = 0
    j = 0
    for i, (start_date, start_nav) in enumerate(points):
        target = start_date + timedelta(days=horizon_days)
        # Move j forward to the first point on or after the target date.
        j = max(j, i)
        while j < len(points) and points[j][0] < target:
            j += 1
        if j >= len(points):
            break  # not enough future data for this start point
        windows += 1
        if points[j][1] > start_nav:
            ups += 1

    if windows < MIN_WINDOWS:
        return 0.5, {
            "method": "coin flip",
            "reason": f"only {windows} past {horizon_days}-day windows saved; need {MIN_WINDOWS}",
            "windows": windows,
            "ups": ups,
        }
    probability = (ups + 1) / (windows + 2)
    return probability, {
        "method": "base rate with Laplace smoothing",
        "windows": windows,
        "ups": ups,
    }


def week_id(day: date) -> str:
    """'2026-W53' style label, used so we forecast once per week."""
    year, week, _ = day.isocalendar()
    return f"{year}-W{week:02d}"


def goal_chance(
    past_weekly_savings: list[float],
    amount_left: float,
    weeks_left: int,
    simulations: int = 2000,
    seed: Optional[int] = None,
) -> Optional[float]:
    """Chance (0 to 1) of saving `amount_left` within `weeks_left` weeks.

    Returns None when there is not enough history (fewer than 4 weeks),
    because a guess from 1 or 2 weeks would mislead the player.
    """
    if amount_left <= 0:
        return 1.0
    if weeks_left <= 0:
        return 0.0
    if len(past_weekly_savings) < 4:
        return None

    rng = random.Random(seed)  # a seed makes tests repeatable
    successes = 0
    for _ in range(simulations):
        # Pick a random past week for each future week, then add them up.
        total = sum(rng.choice(past_weekly_savings) for _ in range(weeks_left))
        if total >= amount_left:
            successes += 1
    return successes / simulations
