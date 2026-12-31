"""
models.py - the shapes of the data our API sends and receives.

FastAPI uses these Pydantic "models" for three jobs at once:
    1. It checks incoming requests. If a field is missing or the wrong type,
       the caller gets a clear 422 error and our code never sees bad data.
    2. It turns our Python objects into JSON for the response.
    3. It writes the interactive API docs you see at /docs.

Think of each class as a form with labelled boxes.
"""

from datetime import date, datetime
from typing import Literal, Optional

from pydantic import BaseModel, Field

# ---------------------------------------------------------------------------
# Content: lessons and dreams
# ---------------------------------------------------------------------------


class Quiz(BaseModel):
    question: str
    options: list[str]
    answer_index: int = Field(description="Which option is right, counting from 0")
    why: str = Field(description="One line shown after answering")


class Lesson(BaseModel):
    id: str
    order: int
    title: str
    stone: Literal["lesson"] = "lesson"
    minutes: int = 3
    simple_words: list[str] = Field(description="The lesson, one short line each")
    keywords: list[str] = Field(description="Words the coach uses to find this lesson")
    quiz: Quiz
    unlocks: str = Field(description="The upgrade the player earns, e.g. 'gold paint'")


class DreamPart(BaseModel):
    name: str
    share: float = Field(description="Fraction of the way at which this part appears, 0 to 1")


class Dream(BaseModel):
    id: str
    name: str
    model_file: str = Field(description="Where the 3D model is drawn: a builder in app/web3d/src/world.js")
    parts: list[DreamPart]
    finale: str = Field(description="What happens when the dream is complete")


# ---------------------------------------------------------------------------
# Market data
# ---------------------------------------------------------------------------


class NavRecord(BaseModel):
    scheme_code: str
    scheme_name: str
    nav: float
    nav_date: date


# ---------------------------------------------------------------------------
# News cards
# ---------------------------------------------------------------------------


class NewsQuiz(BaseModel):
    question: str
    options: list[str]
    answer_index: int


class NewsCard(BaseModel):
    id: str = Field(description="Stable id made from the link, so a card is never shown twice")
    source: str = Field(description="RBI, SEBI or PIB")
    official_title: str = Field(description="The title exactly as the source published it")
    link: str
    published: Optional[datetime] = None
    topic: str = Field(description="rates, savings_schemes, mutual_funds, banking, tax, scams")
    facts: list[str] = Field(description="Numbers and dates pulled out by plain code")
    summary: str = Field(description="Beginner summary. Falls back to the official title.")
    summary_by: Literal["ai_checked", "official_title"]
    quiz: NewsQuiz
    xp: int = 10


# ---------------------------------------------------------------------------
# Forecast ledger
# ---------------------------------------------------------------------------


class LedgerEntry(BaseModel):
    """One line of the ledger. Entries are only ever added, never edited."""

    seq: int = Field(description="Position in the ledger, starting at 1")
    kind: Literal["forecast", "grade"]
    created_at: datetime
    forecast_id: str
    # For a forecast:
    question: Optional[str] = None
    probability: Optional[float] = Field(default=None, ge=0, le=1)
    due_date: Optional[date] = None
    forecast_type: Optional[str] = None
    inputs: Optional[dict] = Field(default=None, description="The exact data the forecast used")
    method: Optional[str] = None
    # For a grade:
    outcome: Optional[int] = Field(default=None, description="1 if it happened, 0 if not")
    brier: Optional[float] = None
    evidence: Optional[dict] = None
    # Tamper-evidence: each entry carries the fingerprint of the one before it.
    prev_hash: str
    hash: str


class ScoreLine(BaseModel):
    forecast_type: str
    graded: int
    hit_rate: Optional[float]
    brier: Optional[float]
    baseline_brier: float = Field(description="Score of always saying 50%: 0.25")
    skill: Optional[float] = Field(description="Above 0 = better than the coin flip")
    trust_level: Literal["Practice", "Watching", "Proven"]


class Scorecard(BaseModel):
    updated_at: datetime
    ledger_ok: bool = Field(description="False if any ledger entry was changed after saving")
    lines: list[ScoreLine]


# ---------------------------------------------------------------------------
# Coach
# ---------------------------------------------------------------------------


class CoachQuestion(BaseModel):
    # Only the question travels to the server. No names, amounts or goals.
    question: str = Field(min_length=2, max_length=300)


class CoachAnswer(BaseModel):
    answer: str
    lesson_id: Optional[str] = Field(description="The lesson the answer comes from")
    lesson_title: Optional[str] = None
    answered_by: Literal["groq", "cloudflare", "lesson_text", "no_match", "blocked"]
    note: Optional[str] = Field(default=None, description="Why a fallback was used, for learning")
