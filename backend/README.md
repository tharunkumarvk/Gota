# Gota backend (FastAPI)

The backend serves the things every player shares: lessons, dreams, the
daily money-news cards, the forecast ledger and scorecard, and the coach.
A player's own numbers (their dream, savings, streak) never come here.

New to backends? Read [../docs/HOW_THE_BACKEND_WORKS.md](../docs/HOW_THE_BACKEND_WORKS.md) first.

## Run it on your laptop

You need Python 3.11 or newer.

```bash
cd backend
python -m venv .venv
source .venv/bin/activate          # on Windows: .venv\Scripts\activate
pip install -r requirements.txt -r requirements-dev.txt
uvicorn app.main:app --reload
```

Open http://127.0.0.1:8000/docs. FastAPI made that page from the code: every
endpoint, with a **Try it out** button. Try `POST /coach/ask` with
`{"question": "Is my money safe in the bank?"}`.

### Let your phone reach it

Your phone and laptop must be on the same Wi-Fi.

```bash
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Find your laptop's address (`ipconfig` on Windows, `ip addr` on Linux,
System Settings > Wi-Fi on a Mac), for example `192.168.1.5`. In the app,
open **Settings** and type `http://192.168.1.5:8000`.

## Run the tests

```bash
python -m pytest -q
```

Each file in `tests/` tests one part. Read a test to see how a part is meant
to behave; it's often the quickest way to understand it.

## Run the daily job yourself

```bash
python -m jobs.daily_job --no-ai       # no AI keys needed
```

It writes into `../public-data/`. On GitHub it runs by itself every day
(see `.github/workflows/daily-job.yml`).

## Optional: free AI wording

The coach and news cards work without AI. To let a free AI reword them,
make a free account yourself and set the key as an environment variable
before you start the server (never write a key into the code):

```bash
export GROQ_API_KEY="your-key"                    # https://console.groq.com
# or
export CLOUDFLARE_ACCOUNT_ID="..." CLOUDFLARE_API_TOKEN="..."
```

On GitHub, add the same names as repository secrets.

## Where things live

```
app/
  main.py        creates the app and plugs in the routers
  config.py      settings, read from environment variables
  models.py      the shape of every piece of data (Pydantic)
  routers/       one file per group of URLs: thin, they just call services
  services/      the real work: parsing, scoring, checking, AI calls
  content/       lessons.json and dreams.json
jobs/
  daily_job.py   the daily agent loop: sense, check, decide, act, learn
tests/           one test file per service, plus the API and the job
```

## Endpoints

| Method | URL | What you get |
|---|---|---|
| GET | `/health` | Is the server up? Which free AI is set up? |
| GET | `/lessons`, `/lessons/{id}` | The lesson library |
| GET | `/dreams` | Dreams and their parts |
| GET | `/news?topic=&limit=5` | Today's news cards |
| GET | `/ledger`, `/ledger/verify` | Every forecast and grade; tamper check |
| GET | `/scorecard` | How good the forecasts have been |
| GET | `/market/history`, `/market/search?q=` | Saved index-fund prices; fund search on AMFI |
| POST | `/coach/ask` | An answer from the lesson library |

## Honest limits

- The news and price parsers were tested against sample files. The live
  RBI, SEBI, PIB and AMFI pages couldn't be reached from the computer this was
  built on, so check the first real run of the daily job (its `job_report.json`).
- Forecasts start at "Practice" level. They need 30 graded forecasts (about
  30 weeks plus 30 days) before the scorecard says anything strong.
