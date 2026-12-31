"""
dream_path.py - builds the stepping stones from "today" to "dream reached".

The phone app runs the same logic in Dart (app/lib/logic/dream_path.dart),
because a player's money numbers never leave their phone. This Python copy
is here so you can read the idea in a language you know and test it.

How the path is built:
    1. Safety base first. If the player's safety money (emergency fund) has
       not reached its first stage, the first stones fill the safety base.
    2. Then saving stones: the amount left is split into equal weekly steps.
    3. Every 3rd stone is a lesson stone, so learning is mixed into saving.
    4. Checkpoints at 25%, 50% and 75% of the way give a small celebration.

Missed a week? Call replan() with "smaller" (more, smaller steps) or "later"
(same step size, later finish). The player chooses; nobody is scolded.
"""

import math
from typing import Literal

LESSON_EVERY = 3


def build_path(
    dream_price: float,
    saved_so_far: float,
    weekly_amount: float,
    safety_needed: float = 0.0,
) -> list[dict]:
    """Return a list of stones. Each stone is a small dict the app can draw.

    dream_price:   what the dream costs.
    saved_so_far:  what is already saved for this dream.
    weekly_amount: what the player says they can save each week.
    safety_needed: how much safety money is still missing for the first stage.
    """
    if dream_price <= 0 or weekly_amount <= 0:
        raise ValueError("dream price and weekly amount must be more than 0")

    stones: list[dict] = []

    # 1. Safety base stones come first.
    if safety_needed > 0:
        for i in range(math.ceil(safety_needed / weekly_amount)):
            amount = min(weekly_amount, safety_needed - i * weekly_amount)
            stones.append({"type": "safety", "amount": round(amount, 2)})

    # 2. Saving stones for the dream itself.
    left = max(dream_price - saved_so_far, 0)
    saving_count = math.ceil(left / weekly_amount)
    checkpoints = {round(saving_count * f) for f in (0.25, 0.5, 0.75)} - {0}

    for i in range(1, saving_count + 1):
        amount = min(weekly_amount, left - (i - 1) * weekly_amount)
        stones.append({"type": "saving", "amount": round(amount, 2)})
        # 3. A lesson after every few saving stones.
        if i % LESSON_EVERY == 0:
            stones.append({"type": "lesson"})
        # 4. Checkpoints along the way.
        if i in checkpoints:
            percent = round(i / saving_count * 100)
            stones.append({"type": "checkpoint", "percent": percent})

    stones.append({"type": "finale"})
    # Number the stones so the app can show "stone 7 of 40".
    for number, stone in enumerate(stones, start=1):
        stone["number"] = number
    return stones


def replan(
    dream_price: float,
    saved_so_far: float,
    weekly_amount: float,
    choice: Literal["smaller", "later"],
) -> tuple[float, list[dict]]:
    """Gentle re-plan after a missed week.

    "smaller": halve the step so restarting feels easy (at least 10 rupees).
    "later":   keep the step; the path simply gets longer.
    Returns (new weekly amount, new path).
    """
    if choice == "smaller":
        new_amount = max(round(weekly_amount / 2), 10)
    else:
        new_amount = weekly_amount
    return new_amount, build_path(dream_price, saved_so_far, new_amount)
