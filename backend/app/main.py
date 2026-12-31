"""
main.py - the front door of the backend.

Run it from the backend/ folder with:

    uvicorn app.main:app --reload

Then open http://127.0.0.1:8000/docs in your browser. FastAPI builds that
page for you: every endpoint, what it expects and what it returns, with a
"Try it out" button.

What lives where:
    app/main.py       - creates the app and plugs in the routers (this file)
    app/routers/      - one file per group of URLs (lessons, news, coach...)
    app/services/     - the real work: parsing, scoring, checking, AI calls
    app/models.py     - the shapes of the data going in and out
    app/config.py     - settings and secrets (from environment variables)

Keeping routers thin and putting logic in services means you can test the
logic without starting a web server.
"""

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import APP_NAME
from app.routers import coach, content, forecasts, health, market, news

app = FastAPI(
    title=f"{APP_NAME} API",
    version="0.1.0",
    description=(
        f"Free backend for the {APP_NAME} savings game: lessons, dreams, "
        "money news cards, the public forecast ledger and the coach. "
        "Players' money numbers never come here; they stay on their phones."
    ),
)

# CORS lets a web page on another address call this API (useful when you
# try the API from a browser tool). Phones don't need it, but it is harmless.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["GET", "POST"],
    allow_headers=["*"],
)

# Each router adds its own group of URLs.
app.include_router(health.router)
app.include_router(content.router)
app.include_router(market.router)
app.include_router(news.router)
app.include_router(forecasts.router)
app.include_router(coach.router)
