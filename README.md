# Gota

**Drop by drop, build your dream.**

Gota (Spanish for "drop") is a free savings game for Android. You pick a
dream (a bike, a phone, a trip, a house, anything), save a little each week,
and watch your dream get built piece by piece in a 3D world. Short lessons
along the way teach how money works, in plain words. A daily money-news feed
turns official RBI, SEBI and PIB updates into small quiz cards.

The app is for adults (18+). It teaches saving and money basics. It never
tells anyone what to buy or sell, and it never touches anyone's money.

## What's in this repo

| Folder | What it is | Language |
|---|---|---|
| `backend/` | The server: lessons, news cards, the forecast ledger, the coach | Python + FastAPI |
| `backend/jobs/` | The daily job that fetches data and grades forecasts | Python |
| `app/` | The phone app | Dart + Flutter |
| `app/web3d/` | The 3D dream world shown inside the app | JavaScript + three.js |
| `public-data/` | What the daily job writes: news cards, ledger, scorecard | JSON |
| `docs/` | Guides, starting with how the backend works | Markdown |
| `.github/workflows/` | Free robots: tests, the daily job, building the app | YAML |

## Start here

1. **Learn the backend:** read [docs/HOW_THE_BACKEND_WORKS.md](docs/HOW_THE_BACKEND_WORKS.md),
   then run it with [backend/README.md](backend/README.md).
2. **Get the app on your phone:** see [app/README.md](app/README.md). GitHub
   builds the `.apk` for you, so you don't need Flutter on your computer.
3. **Change the 3D world:** see [app/web3d/README.md](app/web3d/README.md).

## How it costs ₹0

- **Phone app:** shared as an `.apk` with friends (no Play Store fee yet).
- **Daily job:** runs on GitHub Actions, free.
- **Data:** saved as JSON files in this repo. Every git commit is a timestamp,
  which is what makes the forecast ledger trustworthy.
- **AI wording:** optional, on free tiers (Groq, then Cloudflare). Without a key,
  the app uses the checked lesson text and official titles. AI only rewords;
  plain code does every number, and code checks the AI didn't change any.
- **Player data:** stays on the phone. The server only ever sees coach questions.

## The one rule

The app teaches; it never advises. No "buy this", no "sell that", no tips.
Only a SEBI-registered adviser may give that kind of advice in India.
