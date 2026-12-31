// dream_path.dart - builds the stepping stones from "today" to "dream reached".
//
// This is the same idea as backend/app/services/dream_path.py, written in
// Dart so it runs on the phone. The player's money numbers never leave the
// phone, so the path has to be worked out here.
//
// How the path is built:
//   1. Safety stones first, until the safety base reaches its first stage
//      (one month of needs).
//   2. Saving stones: the dream's price split into weekly steps.
//   3. Every 3rd saving stone is followed by a lesson stone.
//   4. Checkpoints at 25%, 50% and 75% give a small celebration.
//   5. The finale stone is the dream itself.
//
// Which stones are done is worked out from the money saved so far, so we
// never have to store the stones themselves. Change the weekly amount and
// the path is simply rebuilt.

const int lessonEvery = 3;

class Stone {
  Stone({required this.type, this.amount = 0, this.percent = 0, this.lessonNumber = 0});

  /// 'safety', 'saving', 'lesson', 'checkpoint' or 'finale'
  final String type;

  /// Rupees for a safety or saving stone.
  final double amount;

  /// For a checkpoint: how far along the dream it is (25, 50 or 75).
  final int percent;

  /// For a lesson stone: 0 for the first lesson stone, 1 for the next...
  final int lessonNumber;

  bool done = false;

  Map<String, dynamic> toWorldJson() => {'type': type, 'done': done};
}

/// Build every stone from the very start of the plan.
List<Stone> buildPath({
  required double dreamPrice,
  required double weeklyAmount,
  required double safetyTarget,
}) {
  if (dreamPrice <= 0 || weeklyAmount <= 0) return [];
  final stones = <Stone>[];

  // 1. Safety stones.
  if (safetyTarget > 0) {
    final count = (safetyTarget / weeklyAmount).ceil();
    for (var i = 0; i < count; i++) {
      final left = safetyTarget - i * weeklyAmount;
      stones.add(Stone(type: 'safety', amount: left < weeklyAmount ? left : weeklyAmount));
    }
  }

  // 2, 3 and 4. Saving stones with lessons and checkpoints mixed in.
  final savingCount = (dreamPrice / weeklyAmount).ceil();
  final checkpoints = <int, int>{}; // saving stone number -> percent
  for (final percent in [25, 50, 75]) {
    final at = (savingCount * percent / 100).round();
    if (at > 0) checkpoints[at] = percent;
  }
  var lessonNumber = 0;
  for (var i = 1; i <= savingCount; i++) {
    final left = dreamPrice - (i - 1) * weeklyAmount;
    stones.add(Stone(type: 'saving', amount: left < weeklyAmount ? left : weeklyAmount));
    if (i % lessonEvery == 0) {
      stones.add(Stone(type: 'lesson', lessonNumber: lessonNumber));
      lessonNumber++;
    }
    if (checkpoints.containsKey(i)) {
      stones.add(Stone(type: 'checkpoint', percent: checkpoints[i]!));
    }
  }

  // 5. The dream.
  stones.add(Stone(type: 'finale'));
  return stones;
}

/// Tick the stones the player has already finished.
///
/// safetySaved / dreamSaved: rupees saved so far in each pot.
/// lessonDone(n): true when the n-th lesson stone's lesson is finished.
/// Returns the index of the next stone to do (stones.length when all done).
int markProgress(
  List<Stone> stones, {
  required double safetySaved,
  required double dreamSaved,
  required bool Function(int lessonNumber) lessonDone,
}) {
  var safetyCounted = 0.0;
  var dreamCounted = 0.0;
  var allSavingDone = true;

  for (final stone in stones) {
    switch (stone.type) {
      case 'safety':
        safetyCounted += stone.amount;
        // A small allowance (0.5 rupee) so rounding never blocks a stone.
        stone.done = safetySaved + 0.5 >= safetyCounted;
        break;
      case 'saving':
        dreamCounted += stone.amount;
        stone.done = dreamSaved + 0.5 >= dreamCounted;
        if (!stone.done) allSavingDone = false;
        break;
      case 'lesson':
        stone.done = lessonDone(stone.lessonNumber);
        break;
      case 'checkpoint':
        // Done once every saving stone before it is done.
        stone.done = allSavingDone;
        break;
      case 'finale':
        stone.done = allSavingDone;
        break;
    }
  }

  for (var i = 0; i < stones.length; i++) {
    if (!stones[i].done) return i;
  }
  return stones.length;
}

/// After a missed week the player picks how to carry on. Nobody is scolded.
///   'smaller': halve the weekly step (at least 10 rupees) so restarting is easy.
///   'later':   keep the step; the finish date moves later.
double replanWeeklyAmount(double weeklyAmount, String choice) {
  if (choice == 'smaller') {
    final half = (weeklyAmount / 2).roundToDouble();
    return half < 10 ? 10 : half;
  }
  return weeklyAmount;
}
