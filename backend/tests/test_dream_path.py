from app.services.dream_path import build_path, replan


def test_safety_comes_first_and_path_ends_in_finale():
    stones = build_path(dream_price=6000, saved_so_far=0, weekly_amount=500, safety_needed=1000)
    assert [s["type"] for s in stones[:2]] == ["safety", "safety"]
    assert stones[-1]["type"] == "finale"
    saving = [s for s in stones if s["type"] == "saving"]
    assert sum(s["amount"] for s in saving) == 6000
    checkpoints = [s["percent"] for s in stones if s["type"] == "checkpoint"]
    assert checkpoints == [25, 50, 75]
    assert [s["number"] for s in stones] == list(range(1, len(stones) + 1))


def test_last_step_is_only_what_is_left():
    stones = build_path(1250, 0, 500)
    amounts = [s["amount"] for s in stones if s["type"] == "saving"]
    assert amounts == [500, 500, 250]


def test_replan_smaller_never_below_10():
    amount, _ = replan(1000, 0, 15, "smaller")
    assert amount == 10
    amount, stones = replan(1000, 0, 200, "later")
    assert amount == 200
