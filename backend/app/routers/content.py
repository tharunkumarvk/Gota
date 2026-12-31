"""
content.py (router) - serves the lessons and the dream catalogue.

GET /lessons          all lessons, in order
GET /lessons/{id}     one lesson, or a 404 error if the id is unknown
GET /dreams           the dreams players can pick, with their build parts
"""

from fastapi import APIRouter, HTTPException

from app.models import Dream, Lesson
from app.services import content

router = APIRouter(tags=["content"])


@router.get("/lessons", response_model=list[Lesson])
def list_lessons():
    return content.lessons()


@router.get("/lessons/{lesson_id}", response_model=Lesson)
def get_lesson(lesson_id: str):
    lesson = content.lesson_by_id(lesson_id)
    if lesson is None:
        # HTTPException makes FastAPI reply with that status code and message.
        raise HTTPException(status_code=404, detail=f"No lesson called '{lesson_id}'")
    return lesson


@router.get("/dreams", response_model=list[Dream])
def list_dreams():
    return content.dreams()
