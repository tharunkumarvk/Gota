"""
coach.py - answers a player's question from the checked lesson library.

Step by step:
    1. Safety first: if the question asks what to buy or sell, we politely
       say the coach can't pick investments, and point to the lesson on how
       to think about risk instead.
    2. Find the best matching lesson with simple word matching (scoring
       below). No AI is needed for this, so it is instant and free.
    3. If no lesson matches well enough, say so honestly.
    4. Ask a free AI to reword the lesson as an answer to the question.
    5. Run both safety checks on the AI's reply. If either fails, or the AI
       is unavailable, show the lesson's own words. The answer is always
       correct; only the friendliness changes.

How matching works (a tiny "search engine"):
    Break the question into words, drop filler words like "the" and "is",
    and score each lesson by the words it shares with the question, with
    rare words counting more (see best_lesson). The top score wins.
"""

import re

from app.models import CoachAnswer
from app.services import ai_client, content, safety

STOP_WORDS = {
    "a", "an", "the", "is", "are", "am", "i", "me", "my", "to", "of", "in", "on",
    "for", "and", "or", "what", "how", "why", "do", "does", "can", "should", "it",
    "this", "that", "with", "be", "much", "many", "any", "about", "you", "your",
    "need", "get", "use", "know", "tell",
}
MIN_SCORE = 0.3  # below this, the match is too weak to trust
RISK_LESSON_ID = "risk-and-time"


def _words(text: str) -> set[str]:
    return {w for w in re.findall(r"[a-z0-9]+", text.lower()) if w not in STOP_WORDS}


def _lesson_words(lesson) -> set[str]:
    words = _words(lesson.title)
    for k in lesson.keywords:
        words |= _words(k)
    return words


def best_lesson(question: str):
    """Return (lesson, score) for the closest lesson, or (None, 0).

    Rare words count more than common ones. "fund" appears in many lessons,
    so it says little; "emergency" appears in few, so it says a lot. Each
    shared word scores 1 divided by how many lessons use it. Title words
    get a 50% bonus. (Search engines call this idea "IDF".)
    """
    asked = _words(question)
    all_lessons = content.lessons()
    lesson_words = {lesson.id: _lesson_words(lesson) for lesson in all_lessons}

    # How many lessons use each word?
    used_by: dict[str, int] = {}
    for words in lesson_words.values():
        for w in words:
            used_by[w] = used_by.get(w, 0) + 1

    best, best_score = None, 0.0
    for lesson in all_lessons:
        title_words = _words(lesson.title)
        score = 0.0
        for w in asked & lesson_words[lesson.id]:
            weight = 1 / used_by[w]
            score += weight * (1.5 if w in title_words else 1.0)
        if score > best_score:
            best, best_score = lesson, score
    return best, best_score


def answer(question: str) -> CoachAnswer:
    # 1. Questions asking for picks get a kind, firm "no".
    if safety.looks_like_advice(question) or re.search(
        r"\b(which|best)\b.*\b(stock|share|fund|crypto|ipo)\b", question, re.IGNORECASE
    ):
        risk = content.lesson_by_id(RISK_LESSON_ID)
        return CoachAnswer(
            answer=(
                "I can't pick stocks or funds for anyone - that needs a SEBI-registered "
                "adviser. What I can do is help you understand risk and time, so you can "
                "judge any choice yourself."
            ),
            lesson_id=risk.id if risk else None,
            lesson_title=risk.title if risk else None,
            answered_by="blocked",
        )

    # 2 and 3. Find the lesson.
    lesson, score = best_lesson(question)
    if lesson is None or score < MIN_SCORE:
        return CoachAnswer(
            answer="I don't have a lesson on that yet. Try asking about saving, safety money, "
            "interest, SIPs, insurance, loans or scams.",
            lesson_id=None,
            answered_by="no_match",
        )

    lesson_text = " ".join(lesson.simple_words)

    # 4. Ask the free AI to reword it.
    ai_text, provider_or_reason = ai_client.rewrite(
        lesson_text, f"Answer this question using only the text: {question}"
    )

    # 5. Check it.
    if ai_text and safety.numbers_match_source(ai_text, lesson_text) and not safety.looks_like_advice(ai_text):
        return CoachAnswer(
            answer=ai_text, lesson_id=lesson.id, lesson_title=lesson.title, answered_by=provider_or_reason
        )

    note = provider_or_reason if ai_text is None else "AI reply failed a safety check"
    return CoachAnswer(
        answer=lesson_text,
        lesson_id=lesson.id,
        lesson_title=lesson.title,
        answered_by="lesson_text",
        note=note,
    )
