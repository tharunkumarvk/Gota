from datetime import date

from app.services import amfi
from tests.conftest import SAMPLE_NAV


def test_parse_skips_headings_and_bad_values():
    records = amfi.parse_nav_text(SAMPLE_NAV)
    assert [r.scheme_code for r in records] == ["120716", "120717", "130001"]
    assert records[2].nav == 3012.55  # comma removed
    assert records[0].nav_date == date(2026, 12, 31)


def test_find_scheme_picks_direct_growth():
    records = amfi.parse_nav_text(SAMPLE_NAV)
    fund = amfi.find_scheme(records, ["nifty 50 index", "direct", "growth"])
    assert fund.scheme_code == "120716"
    assert amfi.find_scheme(records, ["gold"]) is None
