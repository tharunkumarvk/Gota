from app.services import ai_client, news
from tests.conftest import SAMPLE_RSS


def test_parse_and_classify():
    items = news.parse_feed(SAMPLE_RSS)
    assert len(items) == 3
    topics = [news.classify(i["title"], i["description"]) for i in items]
    assert topics == ["rates", None, "scams"]  # the auction is noise


def test_facts_are_pulled_out():
    facts = news.extract_facts("Repo stays at 5.25 per cent from 5 December 2026.")
    assert facts == ["5.25 per cent", "5 December 2026"]


def test_card_without_ai_uses_official_title():
    item = news.parse_feed(SAMPLE_RSS)[0]
    card = news.make_card("RBI", item, use_ai=False)
    assert card.summary == card.official_title
    assert card.summary_by == "official_title"
    assert card.quiz.options[card.quiz.answer_index] == "RBI"


def test_ai_summary_with_a_wrong_number_is_rejected(monkeypatch):
    item = news.parse_feed(SAMPLE_RSS)[0]
    monkeypatch.setattr(ai_client, "rewrite", lambda *a, **k: ("The rate is now 6.5 per cent.", "groq"))
    card = news.make_card("RBI", item, use_ai=True)
    assert card.summary_by == "official_title"


def test_good_ai_summary_is_kept(monkeypatch):
    item = news.parse_feed(SAMPLE_RSS)[0]
    good = "The RBI kept its main lending rate at 5.25 per cent, so loan rates may stay the same."
    monkeypatch.setattr(ai_client, "rewrite", lambda *a, **k: (good, "groq"))
    card = news.make_card("RBI", item, use_ai=True)
    assert card.summary_by == "ai_checked" and card.summary == good
