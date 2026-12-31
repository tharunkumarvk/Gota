# Gota phone app (Flutter)

The app shows a 3D world where your dream gets built as you save. It works
fully offline; a server only adds news cards, the forecast scorecard and
friendlier coach answers.

## Get it on your phone (no Flutter needed)

1. Push this repo to GitHub. The **Build APK** workflow runs by itself.
2. On GitHub, open **Actions > Build APK > the latest run**.
3. Under **Artifacts**, download **gota-apk** and unzip it.
4. Copy `app-release.apk` to your Android phone and open it. Android asks
   you to allow installs from that app (Files or Chrome) the first time.

Share the same file with friends.

## Run it from your computer (optional)

Install Flutter (https://docs.flutter.dev/get-started/install), plug in your
phone with USB debugging on, then:

```bash
cd app/web3d && npm install && npm run build && cd ..   # builds the 3D world
flutter create . --platforms=android --project-name moneyproof --org com.gota
python scripts/prepare_android.py
flutter run
```

`flutter create` makes the `android/` folder (it isn't kept in git because
Flutter generates it). `prepare_android.py` then adds internet access, the
app's name and a few settings. Run both once.

## How the code is organised

```
lib/
  main.dart                 starts the app: load content, load the save, show a screen
  app_info.dart             the app's name and colours (rename the app here)
  logic/                    plain Dart, no screens; easy to test
    dream_path.dart         builds the stepping stones and ticks the done ones
    progress_math.dart      XP, levels, weeks, streaks, "on time?" chance, ₹ format
    lesson_search.dart      the offline coach: a tiny search engine over lessons
    lesson.dart             data classes for lessons, dreams, news cards
  state/game_state.dart     everything the app remembers, saved on the phone
  services/
    content_repo.dart       loads lessons and dreams shipped in the app
    api.dart                talks to the backend (only coach questions go out)
  widgets/world_view.dart   shows the 3D world and talks to it
  screens/                  one file per screen
test/logic_test.dart        tests for the logic folder: `flutter test`
```

### How a save works, step by step

1. You tap **Save** and enter what you put aside (you move the money yourself).
2. `GameState.addSaving` fills the safety base first, then the dream.
3. It updates your weekly streak (one shield a month covers a missed week),
   adds XP, and saves everything on the phone.
4. `notifyListeners()` tells every screen to redraw.
5. `WorldView` sends the new progress to the 3D page, which pops in the
   next piece of your dream with a sparkle.
6. When the dream is complete, the world plays its finale, then the
   celebration screen shows your certificate.

## Lessons and dreams

`assets/content/` is a copy of `backend/app/content/`. Edit the backend copy,
then run `cp backend/app/content/*.json app/assets/content/`. A backend test
fails if the two copies differ.
