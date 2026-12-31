# public-data

The daily job (`backend/jobs/daily_job.py`) writes here, and GitHub Actions
commits it once a day. Don't edit these files by hand.

| File | What it holds |
|---|---|
| `market_history.json` | One price (NAV) a day for a Nifty 50 index fund, from AMFI |
| `ledger.jsonl` | Every forecast and grade, one per line, each linked to the one before by a fingerprint (hash) |
| `scorecard.json` | How good the forecasts have been, and their trust level |
| `news_cards.json` | The latest money-news cards |
| `job_report.json` | What the last run did and any errors |

The ledger is "append-only": lines are only ever added. If anyone edits an
old line, its fingerprint stops matching and `GET /ledger/verify` says so.
