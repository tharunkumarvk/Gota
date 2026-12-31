# How the backend works

A beginner's tour of Gota's backend. Read it top to bottom once, with the
code open beside it. Each section names the file to look at.

## 1. What a backend is

The phone app is the **frontend**: what you see and tap. The **backend** is a
program on another computer (a **server**) that the app asks for things over
the internet.

The app asks by sending an **HTTP request** to a **URL**, like:

```
GET http://192.168.1.5:8000/news?limit=5
```

- `GET` is the **method**: "give me something". `POST` means "here is
  something, do something with it".
- `/news` is the **path**: which thing.
- `?limit=5` is a **query parameter**: a small option.

The server answers with a **status code** (`200` = OK, `404` = not found,
`503` = I can't reach something I need) and a **body**, usually **JSON**:

```json
[{"source": "RBI", "summary": "...", "quiz": {...}}]
```

A set of URLs like this is called an **API**.

## 2. FastAPI in one example

Open `backend/app/routers/news.py`. The heart of it is:

```python
@router.get("/news", response_model=list[NewsCard])
def list_news(topic: Optional[str] = None, limit: int = Query(default=5, ge=1, le=50)):
    ...
```

- `@router.get("/news")` says: when a GET request for `/news` arrives, run
  this function.
- The function's arguments become query parameters. FastAPI reads `limit`
  from the URL, turns `"5"` into the number 5, and refuses anything outside
  1 to 50 with a clear error. You wrote no checking code.
- `response_model=list[NewsCard]` says what comes back. FastAPI turns the
  Python objects into JSON and uses this to draw the docs page.

Start the server (`uvicorn app.main:app --reload`) and open `/docs`.
Every endpoint is there with a **Try it out** button. That page is built from
code like the line above.

## 3. Pydantic models: the shape of data

Open `backend/app/models.py`. Each class describes one kind of data:

```python
class CoachQuestion(BaseModel):
    question: str = Field(min_length=2, max_length=300)
```

When the app POSTs `{"question": "hi"}` to `/coach/ask`, FastAPI builds a
`CoachQuestion` from it. Too short or too long, and the request is refused
before your code even runs. Models are a contract between the app and the
server.

## 4. Routers and services: who does what

```
request -> main.py -> routers/coach.py -> services/coach.py -> answer
```

- `main.py` creates the app and plugs in each router.
- **Routers** are thin. They read the request, call a service, return the
  result.
- **Services** do the real work and know nothing about HTTP.

Why split them? You can test a service by calling a plain Python function,
with no server running. Look at `tests/test_coach.py`: it calls
`coach.answer("...")` directly.

## 5. Settings and secrets

Open `backend/app/config.py`. Settings come from **environment variables**:

```python
GROQ_API_KEY = os.getenv("GROQ_API_KEY", "")
```

A key is like a password. If it were written in the code and pushed to
GitHub, anyone could copy it. Environment variables live outside the code, on
your laptop or in GitHub's secret store.

## 6. The daily job: a small agent

Open `backend/jobs/daily_job.py`. It isn't part of the web server. GitHub
Actions runs it once a day (`.github/workflows/daily-job.yml`). It follows
the loop an **agent** follows:

1. **Sense:** download today's fund prices from AMFI and news from RBI,
   SEBI and PIB (`services/amfi.py`, `services/news.py`).
2. **Check:** find forecasts whose date has come and grade them.
3. **Decide:** make this week's forecast (`services/forecaster.py`).
4. **Act:** write news cards, the ledger and the scorecard to `public-data/`.
5. **Learn:** the scorecard decides how much each forecast type is trusted.

Each step catches its own errors, so one broken website doesn't stop the rest.
What happened goes into `public-data/job_report.json`.

## 7. Forecasts that check themselves

**The question.** "Will the Nifty 50 index fund be higher 30 days from now?"

**The method** (`services/forecaster.py`): look back through saved prices and
count how often the price was higher 30 days later. With 60 ups out of 100
windows, the chance is about 60%. A nudge called Laplace's rule,
`(ups + 1) / (windows + 2)`, keeps it from saying 0% or 100% on little data.
With fewer than 20 windows it admits it doesn't know and says 50%.

**The score** (`services/scoring.py`): when a forecast is due, we check what
happened (1 = it went up, 0 = it didn't) and compute the **Brier score**:

```
brier = (probability - outcome) ** 2
```

Said 70% and it happened: `(0.7 - 1)² = 0.09`, good. Said 70% and it
didn't: `(0.7 - 0)² = 0.49`, bad. Lower is better. Always saying 50% scores
0.25 every time, so **skill** compares us with that:

```
skill = 1 - our_average_brier / 0.25
```

Above 0 means better than a coin flip. The trust level rises from Practice
to Watching (30 or more graded, beating the coin flip) to Proven (100 or
more graded, still beating it). Fall back to the coin flip and you drop back
to Practice.

## 8. The ledger: proof nobody cheated

Open `services/ledger.py`. Each forecast and grade is one line in
`public-data/ledger.jsonl`, and each line holds:

- `prev_hash`: the fingerprint of the line before it
- `hash`: the fingerprint of itself

A **hash** (SHA-256) turns any text into a 64-character fingerprint. Change
one letter and the fingerprint changes completely. So if anyone edits an old
forecast to look smarter, its fingerprint no longer matches, and nor does the
next line's `prev_hash`. `Ledger.verify()` walks the chain and finds the first
broken line. Git commits add a second proof: each day's file has a timestamp
on GitHub.

## 9. The coach: search first, AI second

Open `services/coach.py`. To answer "Is my money safe in the bank?":

1. If the question asks what to buy or sell, say kindly that we can't.
2. Find the best lesson with a tiny search engine. Rare words count more
   ("insurance" beats "money"). This is called **IDF** weighting.
3. Ask a free AI to reword the lesson as an answer (`services/ai_client.py`).
4. Check the AI's reply with plain code (`services/safety.py`): every number
   in it must be in the lesson, and it must not sound like advice.
5. If the AI is down or fails a check, show the lesson's own words.

So the answer is always correct. The AI only changes how friendly it sounds.
The phone has the same search built in (`app/lib/logic/lesson_search.dart`),
so the coach works offline too.

## 10. Tests

Open any file in `backend/tests/`. A test is a function that runs some code
and checks the result with `assert`:

```python
def test_forecast_then_grade_keeps_chain_valid(tmp_path):
    ledger = make(tmp_path)
    ledger.add_forecast("f1", "Up in 30 days?", 0.7, date(2027, 1, 30), "market", {"x": 1}, "test")
    ledger.add_grade("f1", 1, {"why": "it went up"})
    assert ledger.verify() == (True, None)
    grade = ledger.entries()[1]
    assert grade.brier == pytest.approx(0.09)  # (0.7 - 1)^2
```

`python -m pytest -q` runs them all. GitHub runs them on every push
(`.github/workflows/backend-tests.yml`). When you change something, run the
tests: if one fails, you broke the behaviour it describes.

`tests/conftest.py` gives every test its own empty data folder, so tests never
touch the real `public-data/`.

## 11. Things to try

1. Add a lesson to `app/content/lessons.json`, restart, and ask the coach
   about it.
2. Add an endpoint `GET /lessons-count` in `routers/content.py` that returns
   `{"count": 20}`. Then write a test for it in `tests/test_api.py`.
3. Run the daily job with `--no-ai` and read `public-data/job_report.json`.
4. Break the ledger on purpose: edit a probability in `ledger.jsonl`, then
   open `/ledger/verify`.

## Words you met

| Word | Meaning |
|---|---|
| API | The set of URLs a server answers |
| Endpoint | One URL plus method, like `GET /news` |
| JSON | Text format for data: `{"key": "value"}` |
| Status code | The number that says how a request went |
| Router | Groups related endpoints |
| Service | Plain code that does the real work |
| Model | The shape of a piece of data, checked automatically |
| Environment variable | A setting stored outside the code |
| Hash | A fingerprint of some text |
| Brier score | How far a forecast was from what happened (lower is better) |
| Agent loop | Sense, check, decide, act, learn, repeated |
