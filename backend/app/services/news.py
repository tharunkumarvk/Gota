"""
news.py - turns official RSS feeds into beginner-friendly news cards.

What is RSS?
    A simple XML file a website publishes listing its latest items
    (title, link, date). Reading it is the polite, official way to follow
    a site - no scraping of web pages needed.

The pipeline for each item:
    1. Keep it only if it is about a topic players care about (rates,
       savings schemes, mutual funds, banking, tax, scams) and is not
       routine noise (auction results, weekly statistics, penalties).
    2. Pull out facts with plain code: percentages, rupee amounts, dates.
    3. Optionally ask the free AI for a 3-line beginner summary of the
       official text - then check every number in it against the source.
       If the check fails, the card shows the official title instead.
    4. Add a one-question quiz made by plain code (always correct).
"""

import hashlib
import re
import xml.etree.ElementTree as ET
from datetime import datetime
from email.utils import parsedate_to_datetime
from typing import Optional

import httpx

from app import config
from app.models import NewsCard, NewsQuiz
from app.services import ai_client, safety

# Topic -> words that mark an item as belonging to it (checked in order).
TOPICS = {
    "scams": ["caution", "fraud", "unauthorised", "unauthorized", "fake", "beware", "fictitious"],
    "savings_schemes": [
        "small savings",
        "public provident fund",
        "ppf",
        "sukanya",
        "national savings",
        "post office",
        "senior citizen savings",
        "kisan vikas",
    ],
    "rates": ["repo rate", "policy rate", "monetary policy", "interest rate", "reverse repo"],
    "mutual_funds": ["mutual fund", "sip", "systematic investment", "nfo", "new fund offer"],
    "tax": ["income tax", "tax slab", "gst", "union budget", "tds"],
    "banking": ["deposit", "dicgc", "savings account", "upi", "kyc", "ombudsman", "customer"],
}

# Routine items that would bore or confuse a beginner.
NOISE = [
    "auction",
    "treasury bill",
    "money market operations",
    "monetary penalty",
    "imposes penalty",
    "invisibles",
    "weekly statistical",
    "lending and deposit rates of scheduled",
    "result of",
    "cut-off",
    "settlement",
]

_PERCENT = re.compile(r"\d+(?:\.\d+)?\s?(?:%|per cent|percent)", re.IGNORECASE)
_RUPEES = re.compile(
    r"(?:₹|rs\.?|inr)\s?[\d,]+(?:\.\d+)?(?:\s?(?:crore|lakh))?", re.IGNORECASE
)
_DATE = re.compile(
    r"\b\d{1,2}(?:st|nd|rd|th)?\s(?:January|February|March|April|May|June|July|August|"
    r"September|October|November|December),?\s\d{4}\b"
)


def parse_feed(xml_text: str) -> list[dict]:
    """Read an RSS (or Atom) feed into a list of {title, link, description, published}."""
    items = []
    root = ET.fromstring(xml_text)
    # RSS 2.0 puts items at channel/item. Atom uses <entry> with a namespace.
    for item in root.iter("item"):
        items.append(
            {
                "title": _text(item, "title"),
                "link": _text(item, "link"),
                "description": _strip_html(_text(item, "description")),
                "published": _parse_date(_text(item, "pubDate")),
            }
        )
    atom = "{http://www.w3.org/2005/Atom}"
    for entry in root.iter(f"{atom}entry"):
        link_el = entry.find(f"{atom}link")
        items.append(
            {
                "title": _text(entry, f"{atom}title"),
                "link": link_el.get("href", "") if link_el is not None else "",
                "description": _strip_html(_text(entry, f"{atom}summary")),
                "published": _parse_date(_text(entry, f"{atom}updated")),
            }
        )
    return [i for i in items if i["title"] and i["link"]]


def _text(element, tag: str) -> str:
    found = element.find(tag)
    return (found.text or "").strip() if found is not None else ""


def _strip_html(text: str) -> str:
    return re.sub(r"<[^>]+>", " ", text or "").replace("&nbsp;", " ").strip()


def _parse_date(text: str) -> Optional[datetime]:
    if not text:
        return None
    try:
        return parsedate_to_datetime(text)
    except (TypeError, ValueError):
        pass
    try:
        return datetime.fromisoformat(text.replace("Z", "+00:00"))
    except ValueError:
        return None


def classify(title: str, description: str = "") -> Optional[str]:
    """Return the topic for an item, or None if it is noise or off-topic."""
    text = f"{title} {description}".lower()
    if any(word in text for word in NOISE):
        return None
    for topic, words in TOPICS.items():
        if any(re.search(rf"\b{re.escape(w)}\b", text) for w in words):
            return topic
    return None


def extract_facts(text: str) -> list[str]:
    """Pull percentages, rupee amounts and dates out of the text, in order, without repeats."""
    facts = []
    for pattern in (_PERCENT, _RUPEES, _DATE):
        for match in pattern.findall(text):
            cleaned = " ".join(match.split())
            if cleaned not in facts:
                facts.append(cleaned)
    return facts[:6]


def make_quiz(source: str) -> NewsQuiz:
    """A simple quiz that is always correct: who announced this?"""
    options = ["RBI", "SEBI", "PIB (the government's press office)"]
    names = ["RBI", "SEBI", "PIB"]
    return NewsQuiz(
        question="Who announced this news?",
        options=options,
        answer_index=names.index(source) if source in names else 0,
    )


def make_card(source: str, item: dict, use_ai: bool = True) -> Optional[NewsCard]:
    """Build one card from one feed item, or None if the item is off-topic."""
    topic = classify(item["title"], item.get("description", ""))
    if topic is None:
        return None

    official_text = f"{item['title']}. {item.get('description', '')}".strip()
    summary, summary_by = item["title"], "official_title"

    if use_ai:
        ai_text, _provider = ai_client.rewrite(
            official_text,
            "Explain this official announcement to a beginner in at most 3 short sentences.",
        )
        # Keep the AI summary only if it passes BOTH safety checks.
        if (
            ai_text
            and safety.numbers_match_source(ai_text, official_text)
            and not safety.looks_like_advice(ai_text)
        ):
            summary, summary_by = ai_text, "ai_checked"

    return NewsCard(
        id=hashlib.sha1(item["link"].encode("utf-8")).hexdigest()[:16],
        source=source,
        official_title=item["title"],
        link=item["link"],
        published=item.get("published"),
        topic=topic,
        facts=extract_facts(official_text),
        summary=summary,
        summary_by=summary_by,
        quiz=make_quiz(source),
    )


def fetch_feed(url: str, timeout: float = 30) -> str:
    response = httpx.get(
        url, headers={"User-Agent": config.USER_AGENT}, timeout=timeout, follow_redirects=True
    )
    response.raise_for_status()
    return response.text


def collect_cards(use_ai: bool = True, max_cards: int = 20) -> tuple[list[NewsCard], list[str]]:
    """Fetch every configured feed and build cards.

    Returns (cards, problems). One broken feed never stops the others;
    its problem is reported instead.
    """
    cards: list[NewsCard] = []
    problems: list[str] = []
    seen_ids = set()
    for source, urls in config.NEWS_FEEDS.items():
        for url in urls:
            try:
                items = parse_feed(fetch_feed(url))
            except Exception as error:
                problems.append(f"{source} feed failed: {type(error).__name__}")
                continue
            for item in items:
                if len(cards) >= max_cards:
                    break
                card = make_card(source, item, use_ai=use_ai)
                if card and card.id not in seen_ids:
                    seen_ids.add(card.id)
                    cards.append(card)
    # Newest first; cards without a date go last.
    cards.sort(key=lambda c: c.published.timestamp() if c.published else 0, reverse=True)
    return cards, problems
