"""
coach.py (router) - ask the coach a question.

POST /coach/ask   body: {"question": "How much safety money do I need?"}

Only the question text is sent. The app never sends names, amounts or
goals here, so the coach (and any free AI behind it) never sees them.
"""

from fastapi import APIRouter

from app.models import CoachAnswer, CoachQuestion
from app.services import coach

router = APIRouter(prefix="/coach", tags=["coach"])


@router.post("/ask", response_model=CoachAnswer)
def ask(body: CoachQuestion):
    return coach.answer(body.question)
