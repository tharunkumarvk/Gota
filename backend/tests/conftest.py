"""
conftest.py - shared test setup that pytest loads automatically.

The `data_dir` fixture points the backend at a fresh, empty temporary
folder for each test, so tests never touch the real public-data/ files.
It also switches the AI off, so tests never call the internet.
"""

import pytest

from app import config


@pytest.fixture(autouse=True)
def data_dir(tmp_path, monkeypatch):
    monkeypatch.setattr(config, "DATA_DIR", tmp_path)
    monkeypatch.setattr(config, "GROQ_API_KEY", "")
    monkeypatch.setattr(config, "CLOUDFLARE_ACCOUNT_ID", "")
    monkeypatch.setattr(config, "CLOUDFLARE_API_TOKEN", "")
    return tmp_path


SAMPLE_NAV = """Scheme Code;ISIN Div Payout/ ISIN Growth;ISIN Div Reinvestment;Scheme Name;Net Asset Value;Date

Open Ended Schemes(Equity Scheme - Index Funds)

Example Mutual Fund

120716;INF000000001;-;Example Nifty 50 Index Fund - Direct Plan - Growth;152.1234;31-Dec-2026
120717;INF000000002;-;Example Nifty 50 Index Fund - Regular Plan - Growth;148.0000;31-Dec-2026
130001;INF000000003;-;Example Liquid Fund - Direct Plan - Growth;3,012.55;31-Dec-2026
130002;INF000000004;-;Broken Fund - Direct Plan - Growth;N.A.;31-Dec-2026
"""

SAMPLE_RSS = """<?xml version="1.0"?>
<rss version="2.0"><channel><title>PRESS RELEASES FROM RBI</title><link>https://rbi.org.in</link>
<description>x</description>
<item><title>RBI keeps the repo rate unchanged at 5.25 per cent</title>
<link>https://example.org/pr/1</link><description>The policy repo rate stays at 5.25 per cent from 5 December 2026.</description>
<pubDate>Thu, 31 Dec 2026 18:15:00 +0530</pubDate></item>
<item><title>Result of the 91-day Treasury Bill auction</title>
<link>https://example.org/pr/2</link><description>Auction result</description>
<pubDate>Thu, 31 Dec 2026 17:00:00 +0530</pubDate></item>
<item><title>Caution against fake loan apps</title>
<link>https://example.org/pr/3</link><description>Public cautioned.</description>
<pubDate>Wed, 30 Dec 2026 10:00:00 +0530</pubDate></item>
</channel></rss>"""
