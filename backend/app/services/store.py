"""
store.py - reads and writes the small JSON files in public-data/.

Why files and not a database?
    For a free app with a few friends, the daily job only writes a handful
    of small files a day. Files are free, easy to inspect, and GitHub keeps
    their full history. When the app grows, these two functions are the
    only place you'd change to switch to a real database.

The files:
    market_history.json  - daily NAV of the index fund we use for "the market"
    news_cards.json      - the latest beginner news cards
    ledger.jsonl         - the forecast ledger (see ledger.py)
    scorecard.json       - scores built from the ledger
    job_report.json      - what the last daily job did, for debugging
"""

import json
from pathlib import Path
from typing import Any

from app import config


def path(name: str) -> Path:
    return config.DATA_DIR / name


def read_json(name: str, default: Any) -> Any:
    """Read a JSON file, or return `default` if it doesn't exist yet."""
    file = path(name)
    if not file.exists():
        return default
    return json.loads(file.read_text(encoding="utf-8"))


def write_json(name: str, data: Any) -> None:
    """Write a JSON file safely: write a temporary file, then rename it.

    Renaming is all-or-nothing, so a crash halfway never leaves a broken,
    half-written file behind.
    """
    file = path(name)
    file.parent.mkdir(parents=True, exist_ok=True)
    temp = file.with_suffix(file.suffix + ".tmp")
    temp.write_text(json.dumps(data, indent=2, ensure_ascii=False, default=str), encoding="utf-8")
    temp.replace(file)
