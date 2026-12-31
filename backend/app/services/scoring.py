"""
scoring.py - turns graded forecasts into an honest scorecard.

Key ideas (explained simply):

    Brier score
        For one forecast: (probability given - what happened) squared,
        where "what happened" is 1 (yes) or 0 (no).
        Average it over many forecasts. 0 is perfect; lower is better.
        Example: said 70%, it happened -> (0.7 - 1)^2 = 0.09.

    Baseline
        Someone who always says "50%" scores exactly 0.25 every time.
        If we can't beat 0.25, we have no real skill.

    Skill score
        1 - (our Brier / baseline Brier).
        Above 0 = better than the coin flip, 0 = the same, below 0 = worse.

    Trust levels (thresholds chosen in the design doc, easy to change):
        Practice: fewer than 30 graded, or not beating the baseline.
        Watching: 30+ graded and beating the baseline.
        Proven:   100+ graded and beating the baseline.
"""

from collections import defaultdict
from datetime import datetime, timezone

from app.models import LedgerEntry, ScoreLine, Scorecard

BASELINE_BRIER = 0.25
WATCHING_MIN = 30
PROVEN_MIN = 100


def trust_level(graded: int, skill: float | None) -> str:
    """Pick the badge for one forecast type."""
    if skill is None or skill <= 0 or graded < WATCHING_MIN:
        return "Practice"
    if graded >= PROVEN_MIN:
        return "Proven"
    return "Watching"


def build_scorecard(entries: list[LedgerEntry], ledger_ok: bool) -> Scorecard:
    """Group graded forecasts by type and score each group."""
    forecasts = {e.forecast_id: e for e in entries if e.kind == "forecast"}
    grades = [e for e in entries if e.kind == "grade"]

    # forecast_type -> list of (probability, outcome, brier)
    by_type: dict[str, list[tuple[float, int, float]]] = defaultdict(list)
    for g in grades:
        f = forecasts.get(g.forecast_id)
        if f is None:
            continue  # a grade without its forecast would be a ledger error
        by_type[f.forecast_type].append((f.probability, g.outcome, g.brier))

    # Show forecast types that have no grades yet, too, so players see them.
    for f in forecasts.values():
        by_type.setdefault(f.forecast_type, [])

    lines = []
    for forecast_type, rows in sorted(by_type.items()):
        graded = len(rows)
        if graded == 0:
            lines.append(
                ScoreLine(
                    forecast_type=forecast_type,
                    graded=0,
                    hit_rate=None,
                    brier=None,
                    baseline_brier=BASELINE_BRIER,
                    skill=None,
                    trust_level="Practice",
                )
            )
            continue
        # A "hit" means the forecast leaned the right way:
        # said more than 50% and it happened, or less than 50% and it didn't.
        hits = sum(1 for p, o, _ in rows if (p > 0.5 and o == 1) or (p < 0.5 and o == 0))
        brier = sum(b for _, _, b in rows) / graded
        skill = 1 - brier / BASELINE_BRIER
        lines.append(
            ScoreLine(
                forecast_type=forecast_type,
                graded=graded,
                hit_rate=round(hits / graded, 3),
                brier=round(brier, 4),
                baseline_brier=BASELINE_BRIER,
                skill=round(skill, 3),
                trust_level=trust_level(graded, skill),
            )
        )

    return Scorecard(updated_at=datetime.now(timezone.utc), ledger_ok=ledger_ok, lines=lines)
