from app.services import ai_client, coach


def test_finds_the_safety_money_lesson():
    lesson, score = coach.best_lesson("How much emergency fund do I need?")
    assert lesson.id == "safety-money" and score > 0


def test_picks_are_refused():
    result = coach.answer("Which stock should I buy?")
    assert result.answered_by == "blocked"


def test_without_ai_the_lesson_text_is_shown():
    result = coach.answer("What is a SIP?")
    assert result.answered_by == "lesson_text"
    assert result.lesson_id == "sip"
    assert "SIP" in result.answer


def test_unknown_topic():
    assert coach.answer("Tell me a joke about cricket").answered_by == "no_match"


def test_ai_reply_is_used_only_when_it_passes_checks(monkeypatch):
    monkeypatch.setattr(ai_client, "rewrite", lambda *a, **k: ("A SIP adds money to a fund every month.", "groq"))
    assert coach.answer("What is a SIP?").answered_by == "groq"
    monkeypatch.setattr(ai_client, "rewrite", lambda *a, **k: ("A SIP gives 15 percent every year.", "groq"))
    assert coach.answer("What is a SIP?").answered_by == "lesson_text"


def test_a_range_of_questions_find_the_right_lesson():
    cases = {
        "Is my money safe in the bank?": "deposit-insurance",
        "What is the repo rate?": "repo-rate",
        "someone asked for my OTP": "scams",
        "how does compounding work": "money-tree",
        "what is an EMI on my education loan": "loans-emi",
        "how do I make a budget": "simple-budget",
        "what is PPF": "small-savings",
        "where should I keep my emergency fund": "where-keep-safety",
    }
    for question, expected in cases.items():
        lesson, _ = coach.best_lesson(question)
        assert lesson.id == expected, question
