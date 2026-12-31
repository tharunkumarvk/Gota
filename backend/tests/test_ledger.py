from datetime import date

import pytest

from app.services.ledger import Ledger


def make(tmp_path):
    return Ledger(tmp_path / "ledger.jsonl")


def test_forecast_then_grade_keeps_chain_valid(tmp_path):
    ledger = make(tmp_path)
    ledger.add_forecast("f1", "Up in 30 days?", 0.7, date(2027, 1, 30), "market", {"x": 1}, "test")
    ledger.add_grade("f1", 1, {"why": "it went up"})
    assert ledger.verify() == (True, None)
    grade = ledger.entries()[1]
    assert grade.brier == pytest.approx(0.09)  # (0.7 - 1)^2


def test_editing_an_old_line_is_detected(tmp_path):
    ledger = make(tmp_path)
    ledger.add_forecast("f1", "Q1", 0.6, date(2027, 1, 30), "market", {}, "test")
    ledger.add_forecast("f2", "Q2", 0.4, date(2027, 2, 6), "market", {}, "test")
    text = ledger.path.read_text()
    ledger.path.write_text(text.replace('"probability":0.6', '"probability":0.9'))
    assert ledger.verify() == (False, 1)


def test_deleting_a_line_is_detected(tmp_path):
    ledger = make(tmp_path)
    for i in range(3):
        ledger.add_forecast(f"f{i}", "Q", 0.5, date(2027, 1, 30), "market", {}, "test")
    lines = ledger.path.read_text().splitlines()
    ledger.path.write_text("\n".join([lines[0], lines[2]]) + "\n")
    ok, broken_at = ledger.verify()
    assert not ok


def test_duplicates_and_double_grades_are_refused(tmp_path):
    ledger = make(tmp_path)
    ledger.add_forecast("f1", "Q", 0.5, date(2027, 1, 30), "market", {}, "test")
    with pytest.raises(ValueError):
        ledger.add_forecast("f1", "Q", 0.5, date(2027, 1, 30), "market", {}, "test")
    ledger.add_grade("f1", 0, {})
    with pytest.raises(ValueError):
        ledger.add_grade("f1", 1, {})


def test_due_ungraded(tmp_path):
    ledger = make(tmp_path)
    ledger.add_forecast("past", "Q", 0.5, date(2027, 1, 1), "market", {}, "test")
    ledger.add_forecast("future", "Q", 0.5, date(2027, 6, 1), "market", {}, "test")
    due = [e.forecast_id for e in ledger.due_ungraded(date(2027, 2, 1))]
    assert due == ["past"]
