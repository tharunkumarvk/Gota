"""
health.py - "are you alive?" endpoints.

Hosting services and the phone app call GET /health to check the server
is up before asking for anything else.
"""

from datetime import datetime, timezone

from fastapi import APIRouter

from app import config

router = APIRouter(tags=["health"])


@router.get("/")
def home():
    """A friendly hello, with a pointer to the interactive docs."""
    return {"app": f"{config.APP_NAME} API", "docs": "/docs"}


@router.get("/health")
def health():
    return {
        "status": "ok",
        "time": datetime.now(timezone.utc).isoformat(),
        # Shows which free AI providers are configured, without revealing keys.
        "ai_providers": {
            "groq": bool(config.GROQ_API_KEY),
            "cloudflare": bool(config.CLOUDFLARE_ACCOUNT_ID and config.CLOUDFLARE_API_TOKEN),
        },
    }
