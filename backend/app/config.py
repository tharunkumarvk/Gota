"""
config.py - all the settings for the backend, in one place.

Why a separate file?
    If every file read environment variables on its own, you would have to
    hunt through the whole project to see what can be configured. Keeping
    them here means one look tells you everything.

How settings work:
    Each setting has a safe default, so the backend runs with zero setup.
    You can override any of them with an environment variable, for example:

        export GROQ_API_KEY="your-key"      (Linux / macOS)
        set GROQ_API_KEY=your-key           (Windows cmd)

    Secrets like API keys are NEVER written in code. They only come from the
    environment, so they never end up on GitHub by accident.
"""

import os
from pathlib import Path

# ---------------------------------------------------------------------------
# Folders
# ---------------------------------------------------------------------------

# This file lives in backend/app/, so .parent is backend/app and
# .parent.parent is backend/. The repository root is one level above that.
BACKEND_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = BACKEND_DIR.parent

# Lessons, dreams and other hand-written content that ships with the app.
CONTENT_DIR = BACKEND_DIR / "app" / "content"

# Files the daily job writes: NAV snapshot, news cards, ledger, scorecard.
# The GitHub Actions workflow commits this folder, so anyone can read it.
DATA_DIR = Path(os.getenv("MONEYPROOF_DATA_DIR", REPO_ROOT / "public-data"))

# ---------------------------------------------------------------------------
# Free AI providers (all optional)
# ---------------------------------------------------------------------------
# If none of these are set, the coach still works: it simply shows the
# matching lesson text exactly as written. The AI only rewrites words.

GROQ_API_KEY = os.getenv("GROQ_API_KEY", "")
GROQ_MODEL = os.getenv("GROQ_MODEL", "openai/gpt-oss-120b")
GROQ_URL = "https://api.groq.com/openai/v1/chat/completions"

CLOUDFLARE_ACCOUNT_ID = os.getenv("CLOUDFLARE_ACCOUNT_ID", "")
CLOUDFLARE_API_TOKEN = os.getenv("CLOUDFLARE_API_TOKEN", "")
CLOUDFLARE_MODEL = os.getenv("CLOUDFLARE_MODEL", "@cf/meta/llama-3.2-1b-instruct")

# How long (seconds) we wait for an AI reply before giving up and showing
# the plain lesson text instead. Players should never stare at a spinner.
AI_TIMEOUT_SECONDS = float(os.getenv("AI_TIMEOUT_SECONDS", "8"))

# ---------------------------------------------------------------------------
# Free official data sources
# ---------------------------------------------------------------------------

AMFI_NAV_URL = "https://www.amfiindia.com/spages/NAVAll.txt"

# Official RSS feeds. RBI allows its material to be reproduced accurately,
# without changes, with credit to RBI - so news cards always quote the
# official title as published and link back to the source.
NEWS_FEEDS = {
    "RBI": [
        "https://rbi.org.in/pressreleases_rss.xml",
        "https://rbi.org.in/notifications_rss.xml",
    ],
    "SEBI": ["https://www.sebi.gov.in/sebirss.xml"],
    "PIB": ["https://www.pib.gov.in/RssMain.aspx?ModId=6&Lang=1&Regid=3"],
}

# A polite name for our requests, so site owners can see who is calling.
# It deliberately contains no personal details.
# The app's name in one place, so renaming it later is a one-line change.
APP_NAME = "Gota"

USER_AGENT = f"{APP_NAME}/0.1 (free open-source savings game; daily fetch)"

# The index fund we use as a free, legal stand-in for "the market".
# Its NAV moves almost exactly with the Nifty 50. We find it by name,
# so this is a list of words that must all appear in the scheme name.
MARKET_PROXY_NAME_WORDS = ["nifty 50 index", "direct", "growth"]
