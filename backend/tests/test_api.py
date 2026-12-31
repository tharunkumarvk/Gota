from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_health_and_content():
    assert client.get("/health").json()["status"] == "ok"
    lessons = client.get("/lessons").json()
    assert len(lessons) == 20 and lessons[0]["order"] == 1
    assert client.get("/lessons/sip").json()["id"] == "sip"
    assert client.get("/lessons/nope").status_code == 404
    assert len(client.get("/dreams").json()) == 9


def test_empty_data_is_handled():
    assert client.get("/news").json() == []
    assert client.get("/ledger").json() == []
    assert client.get("/ledger/verify").json()["ok"] is True
    assert client.get("/scorecard").json()["lines"] == []


def test_coach_endpoint_validates_input():
    assert client.post("/coach/ask", json={"question": "What is inflation?"}).json()["lesson_id"] == "inflation"
    assert client.post("/coach/ask", json={}).status_code == 422
