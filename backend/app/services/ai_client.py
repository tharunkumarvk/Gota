"""
ai_client.py - asks a FREE AI model to rewrite text in friendly words.

Important: the AI never decides facts or numbers. It only gets a piece of
checked text (a lesson, or an official announcement) and is asked to say it
more simply. Callers then run the safety checks in safety.py on the reply.

Providers, tried in order:
    1. Groq free plan        - best quality of the free options
    2. Cloudflare Workers AI - smaller model, used if Groq is busy or not set up
If both fail (or no keys are set), we return None and the caller shows the
original text. The player still gets a correct answer, just less chatty.

Both providers accept a list of "messages":
    system: the rules the model must follow
    user:   the actual text to rewrite
"""

from typing import Optional

import httpx

from app import config

SYSTEM_RULES = (
    "You rewrite money lessons for beginners in India. "
    "Use short, friendly sentences and everyday words. "
    "Use ONLY facts and numbers that appear in the text you are given. "
    "Never add new numbers. Never tell anyone to buy, sell or hold any stock, "
    "fund or other investment. If the text does not answer the question, "
    "say so in one sentence. Answer in at most 4 sentences."
)


def rewrite(source_text: str, request: str) -> tuple[Optional[str], str]:
    """Return (rewritten_text, provider) or (None, reason_for_failure)."""
    messages = [
        {"role": "system", "content": SYSTEM_RULES},
        {"role": "user", "content": f"{request}\n\nText:\n{source_text}"},
    ]
    reasons = []

    if config.GROQ_API_KEY:
        text = _try_groq(messages, reasons)
        if text:
            return text, "groq"
    else:
        reasons.append("groq: no key set")

    if config.CLOUDFLARE_ACCOUNT_ID and config.CLOUDFLARE_API_TOKEN:
        text = _try_cloudflare(messages, reasons)
        if text:
            return text, "cloudflare"
    else:
        reasons.append("cloudflare: no key set")

    return None, "; ".join(reasons)


def _try_groq(messages: list[dict], reasons: list[str]) -> Optional[str]:
    try:
        response = httpx.post(
            config.GROQ_URL,
            headers={"Authorization": f"Bearer {config.GROQ_API_KEY}"},
            json={"model": config.GROQ_MODEL, "messages": messages, "temperature": 0.2},
            timeout=config.AI_TIMEOUT_SECONDS,
        )
        if response.status_code == 429:
            reasons.append("groq: free daily limit reached")
            return None
        response.raise_for_status()
        return response.json()["choices"][0]["message"]["content"].strip()
    except Exception as error:  # any network or format problem -> fall back
        reasons.append(f"groq: {type(error).__name__}")
        return None


def _try_cloudflare(messages: list[dict], reasons: list[str]) -> Optional[str]:
    url = (
        "https://api.cloudflare.com/client/v4/accounts/"
        f"{config.CLOUDFLARE_ACCOUNT_ID}/ai/run/{config.CLOUDFLARE_MODEL}"
    )
    try:
        response = httpx.post(
            url,
            headers={"Authorization": f"Bearer {config.CLOUDFLARE_API_TOKEN}"},
            json={"messages": messages},
            timeout=config.AI_TIMEOUT_SECONDS,
        )
        response.raise_for_status()
        return response.json()["result"]["response"].strip()
    except Exception as error:
        reasons.append(f"cloudflare: {type(error).__name__}")
        return None
