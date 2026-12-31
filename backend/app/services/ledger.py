"""
ledger.py - the prediction ledger: a list of forecasts that can't be
secretly changed.

The big idea (the same one a blockchain uses, without the hype):
    Every entry stores a "fingerprint" (a SHA-256 hash) of its own content
    PLUS the fingerprint of the entry before it. If anyone edits an old
    entry, its fingerprint changes, which breaks the link to the next entry.
    verify() walks the chain and spots the break.

    On top of that, the daily job commits ledger.jsonl to GitHub, so git's
    own history also records exactly when each line was added.

File format:
    "JSON Lines" (.jsonl): one JSON object per line. Adding a forecast means
    appending one line. We never rewrite earlier lines.

Rules:
    - A forecast is written BEFORE its answer is known.
    - A grade is a separate, later entry pointing at the forecast's id.
      We never edit the forecast itself to add the result.
"""

import hashlib
import json
from datetime import date, datetime, timezone
from pathlib import Path
from typing import Optional

from app.models import LedgerEntry

# The "previous hash" of the very first entry. Any fixed text works.
GENESIS_HASH = "0" * 64


def _fingerprint(fields: dict) -> str:
    """Make a SHA-256 fingerprint of a dict.

    sort_keys=True matters: Python dicts can list keys in any order, and the
    same data must always give the same fingerprint.
    """
    text = json.dumps(fields, sort_keys=True, default=str, separators=(",", ":"))
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


class Ledger:
    """Read, add to and check the ledger file."""

    def __init__(self, path: Path):
        self.path = Path(path)

    # ------------------------------------------------------------------ read

    def entries(self) -> list[LedgerEntry]:
        """Return every entry in order. An empty or missing file = empty list."""
        if not self.path.exists():
            return []
        result = []
        with self.path.open("r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if line:  # skip blank lines
                    result.append(LedgerEntry(**json.loads(line)))
        return result

    # ------------------------------------------------------------------ add

    def _append(self, fields: dict) -> LedgerEntry:
        """Add one entry to the end of the file, linking it to the last one."""
        existing = self.entries()
        prev_hash = existing[-1].hash if existing else GENESIS_HASH
        fields["seq"] = len(existing) + 1
        fields["prev_hash"] = prev_hash
        fields["hash"] = ""  # placeholder until we know the fingerprint
        draft = LedgerEntry(**fields)
        # The hash covers every field except the hash itself. We fingerprint
        # the entry exactly as it will be saved (same JSON verify() reads),
        # so the two always agree.
        entry = draft.model_copy(update={"hash": _fingerprint(_canonical(draft))})

        self.path.parent.mkdir(parents=True, exist_ok=True)
        # "a" = append mode: we add to the end and never touch earlier lines.
        with self.path.open("a", encoding="utf-8") as f:
            f.write(entry.model_dump_json() + "\n")
        return entry

    def add_forecast(
        self,
        forecast_id: str,
        question: str,
        probability: float,
        due_date: date,
        forecast_type: str,
        inputs: dict,
        method: str,
        now: Optional[datetime] = None,
    ) -> LedgerEntry:
        """Record a forecast. Refuses duplicates so a re-run can't log twice."""
        if not 0 <= probability <= 1:
            raise ValueError("probability must be between 0 and 1")
        if any(e.forecast_id == forecast_id and e.kind == "forecast" for e in self.entries()):
            raise ValueError(f"forecast {forecast_id} is already in the ledger")
        return self._append(
            {
                "kind": "forecast",
                "created_at": (now or datetime.now(timezone.utc)).isoformat(),
                "forecast_id": forecast_id,
                "question": question,
                "probability": round(probability, 4),
                "due_date": due_date.isoformat(),
                "forecast_type": forecast_type,
                "inputs": inputs,
                "method": method,
            }
        )

    def add_grade(
        self,
        forecast_id: str,
        outcome: int,
        evidence: dict,
        now: Optional[datetime] = None,
    ) -> LedgerEntry:
        """Record the result of a forecast once its due date has passed."""
        forecast = self.find_forecast(forecast_id)
        if forecast is None:
            raise ValueError(f"no forecast called {forecast_id}")
        if self.is_graded(forecast_id):
            raise ValueError(f"forecast {forecast_id} is already graded")
        if outcome not in (0, 1):
            raise ValueError("outcome must be 1 (happened) or 0 (did not)")
        # Brier score for one forecast: (probability - outcome) squared.
        brier = (forecast.probability - outcome) ** 2
        return self._append(
            {
                "kind": "grade",
                "created_at": (now or datetime.now(timezone.utc)).isoformat(),
                "forecast_id": forecast_id,
                "outcome": outcome,
                "brier": round(brier, 4),
                "evidence": evidence,
            }
        )

    # ------------------------------------------------------------------ look up

    def find_forecast(self, forecast_id: str) -> Optional[LedgerEntry]:
        for e in self.entries():
            if e.kind == "forecast" and e.forecast_id == forecast_id:
                return e
        return None

    def is_graded(self, forecast_id: str) -> bool:
        return any(e.kind == "grade" and e.forecast_id == forecast_id for e in self.entries())

    def due_ungraded(self, today: date) -> list[LedgerEntry]:
        """Forecasts whose due date has arrived but which have no grade yet."""
        graded = {e.forecast_id for e in self.entries() if e.kind == "grade"}
        return [
            e
            for e in self.entries()
            if e.kind == "forecast" and e.due_date <= today and e.forecast_id not in graded
        ]

    # ------------------------------------------------------------------ check

    def verify(self) -> tuple[bool, Optional[int]]:
        """Check the whole chain.

        Returns (True, None) if every entry is untouched, or
        (False, seq) with the first entry that was changed or out of place.
        """
        prev_hash = GENESIS_HASH
        for position, entry in enumerate(self.entries(), start=1):
            if entry.seq != position or entry.prev_hash != prev_hash:
                return False, entry.seq
            if _fingerprint(_canonical(entry)) != entry.hash:
                return False, entry.seq
            prev_hash = entry.hash
        return True, None


def _canonical(entry: LedgerEntry) -> dict:
    """The entry as saved in the file, minus its own hash field."""
    fields = json.loads(entry.model_dump_json())
    fields.pop("hash", None)
    return fields
