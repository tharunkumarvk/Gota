"""
amfi.py - reads AMFI's free daily NAV file.

What is a NAV?
    "Net Asset Value" = the price of one unit of a mutual fund, worked out
    once at the end of each working day.

What does the file look like?
    AMFI publishes one big text file every working-day evening. Most lines
    look like this (fields separated by semicolons):

        Scheme Code;ISIN Div Payout/ ISIN Growth;ISIN Div Reinvestment;Scheme Name;Net Asset Value;Date
        120716;INF789F1AUX7;-;UTI Nifty 50 Index Fund - Direct Plan - Growth Option;152.1234;31-Dec-2026

    Mixed in are heading lines such as "Open Ended Schemes(Equity Scheme - Index Funds)"
    and fund house names, which have no semicolons. We simply skip them.

Why plain code and not AI?
    Numbers must be exact. Parsing a file with a few rules is 100% repeatable
    and easy to test, which an AI is not.
"""

from datetime import date, datetime
from typing import Iterable, Optional

import httpx

from app import config
from app.models import NavRecord


def parse_nav_text(text: str) -> list[NavRecord]:
    """Turn the raw NAVAll.txt text into a list of NavRecord objects."""
    records = []
    for line in text.splitlines():
        parts = [p.strip() for p in line.split(";")]
        # A real data line has exactly 6 fields and a numeric scheme code.
        if len(parts) != 6 or not parts[0].isdigit():
            continue
        code, _isin_growth, _isin_reinvest, name, nav_text, date_text = parts
        nav = _to_float(nav_text)
        nav_date = _to_date(date_text)
        if nav is None or nav_date is None:
            continue  # e.g. NAV shown as "N.A." - skip rather than guess
        records.append(NavRecord(scheme_code=code, scheme_name=name, nav=nav, nav_date=nav_date))
    return records


def _to_float(text: str) -> Optional[float]:
    try:
        value = float(text.replace(",", ""))
    except ValueError:
        return None
    return value if value > 0 else None


def _to_date(text: str) -> Optional[date]:
    # AMFI writes dates like 31-Dec-2026.
    try:
        return datetime.strptime(text, "%d-%b-%Y").date()
    except ValueError:
        return None


def find_scheme(records: Iterable[NavRecord], name_words: list[str]) -> Optional[NavRecord]:
    """Find the first scheme whose name contains ALL the given words.

    Example: ["nifty 50 index", "direct", "growth"] finds a direct-plan,
    growth-option Nifty 50 index fund. Matching ignores upper/lower case.
    """
    words = [w.lower() for w in name_words]
    matches = [r for r in records if all(w in r.scheme_name.lower() for w in words)]
    # Sort by scheme code so we always pick the same fund on every run.
    matches.sort(key=lambda r: int(r.scheme_code))
    return matches[0] if matches else None


def fetch_nav_text(timeout: float = 30) -> str:
    """Download today's NAV file. Raises an error if the download fails,
    so the daily job stops instead of saving empty data."""
    headers = {"User-Agent": config.USER_AGENT}
    response = httpx.get(config.AMFI_NAV_URL, headers=headers, timeout=timeout, follow_redirects=True)
    response.raise_for_status()
    return response.text
