"""
content.py - loads the hand-written lessons and dreams from JSON files.

Why JSON files instead of a database?
    Lessons change rarely and are written by people, not by users. A JSON
    file is easy to read, easy to edit, and git shows exactly what changed.

functools.lru_cache means each file is read from disk only once; after
that, Python remembers the result in memory.
"""

import json
from functools import lru_cache

from app import config
from app.models import Dream, Lesson


@lru_cache
def lessons() -> list[Lesson]:
    raw = json.loads((config.CONTENT_DIR / "lessons.json").read_text(encoding="utf-8"))
    items = [Lesson(**item) for item in raw]
    return sorted(items, key=lambda lesson: lesson.order)


@lru_cache
def dreams() -> list[Dream]:
    raw = json.loads((config.CONTENT_DIR / "dreams.json").read_text(encoding="utf-8"))
    return [Dream(**item) for item in raw]


def lesson_by_id(lesson_id: str):
    return next((lesson for lesson in lessons() if lesson.id == lesson_id), None)
