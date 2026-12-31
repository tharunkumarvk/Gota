// progress_math.dart - small, plain helpers for XP, levels, weeks, streaks
// and "will I make it on time?". No Flutter here, so it's easy to test.

import 'dart:math';

// ------------------------------------------------------------------ XP

/// How much XP each action gives. Saving is worth more than reading,
/// because saving is the habit we want.
const int xpSave = 10;
const int xpLesson = 30;
const int xpQuizRight = 10;
const int xpNews = 10;
const int xpCheckpoint = 50;
const int xpDream = 200;

/// Level 1 at 0 XP, level 2 at 100 XP, level 3 at 200 XP, and so on.
int levelFor(int xp) => 1 + xp ~/ 100;

/// XP gathered inside the current level (0 to 99), for the progress bar.
int xpIntoLevel(int xp) => xp % 100;

// ------------------------------------------------------------------ weeks

/// A label like "2026-W53" for the week a day is in (ISO weeks: Monday to Sunday).
String weekId(DateTime day) {
  final d = DateTime.utc(day.year, day.month, day.day);
  // ISO rule: the week belongs to the year of its Thursday.
  final thursday = d.add(Duration(days: 4 - d.weekday));
  final firstDay = DateTime.utc(thursday.year, 1, 1);
  final week = (thursday.difference(firstDay).inDays ~/ 7) + 1;
  return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
}

/// How many whole weeks lie between two days (never negative).
int weeksBetween(DateTime from, DateTime to) {
  final days = DateTime.utc(to.year, to.month, to.day)
      .difference(DateTime.utc(from.year, from.month, from.day))
      .inDays;
  return days <= 0 ? 0 : (days / 7).ceil();
}

/// How many calendar weeks apart two days are: 0 = same week (Monday to
/// Sunday), 1 = the next week, 2 = one whole week skipped in between.
int weeksApart(DateTime earlier, DateTime later) {
  DateTime monday(DateTime d) => DateTime.utc(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));
  final days = monday(later).difference(monday(earlier)).inDays;
  return days <= 0 ? 0 : days ~/ 7;
}

// ------------------------------------------------------------------ streak

/// The result of saving in a week: the new streak and shields left.
class StreakResult {
  StreakResult(this.streak, this.shields, this.usedShield);
  final int streak;
  final int shields;
  final bool usedShield;
}

/// Update the weekly saving streak when the player saves.
///
/// weeksSinceLastSave: 0 = already saved this week, 1 = saved last week,
/// 2 = one week was missed, and so on. A shield covers one missed week,
/// so a single busy week doesn't wipe out a long streak.
StreakResult updateStreak({
  required int streak,
  required int shields,
  required int? weeksSinceLastSave,
}) {
  if (weeksSinceLastSave == null) return StreakResult(1, shields, false); // first save ever
  if (weeksSinceLastSave == 0) return StreakResult(streak, shields, false); // same week
  if (weeksSinceLastSave == 1) return StreakResult(streak + 1, shields, false);
  if (weeksSinceLastSave == 2 && shields > 0) {
    return StreakResult(streak + 1, shields - 1, true);
  }
  return StreakResult(1, shields, false); // start again, no shame
}

// ------------------------------------------------------------------ on time?

/// Chance (0 to 1) of saving [amountLeft] within [weeksLeft] weeks, by
/// replaying the player's own past weeks in random order many times.
///
/// Statisticians call this a "bootstrap". Example: if your last 6 weeks
/// were 500, 0, 500, 700, 500, 300, we pick 6-week-long random mixes of
/// those numbers again and again and count how often the total is enough.
///
/// Returns null with fewer than 4 weeks of history, because a guess from
/// one or two weeks would mislead.
double? goalChance({
  required List<double> pastWeeklySavings,
  required double amountLeft,
  required int weeksLeft,
  int simulations = 2000,
  int? seed,
}) {
  if (amountLeft <= 0) return 1.0;
  if (weeksLeft <= 0) return 0.0;
  if (pastWeeklySavings.length < 4) return null;

  final random = Random(seed);
  var reached = 0;
  for (var s = 0; s < simulations; s++) {
    var total = 0.0;
    for (var w = 0; w < weeksLeft; w++) {
      total += pastWeeklySavings[random.nextInt(pastWeeklySavings.length)];
      if (total >= amountLeft) break;
    }
    if (total >= amountLeft) reached++;
  }
  return reached / simulations;
}

/// Turn a chance into words a beginner reads in one glance.
String chanceInWords(double? chance) {
  if (chance == null) return 'Save for 4 weeks and I can tell you your chances.';
  final percent = (chance * 100).round();
  if (chance >= 0.8) return 'Looking great: about $percent% chance of making it on time.';
  if (chance >= 0.5) return 'On the way: about $percent% chance. A little extra some weeks helps.';
  return 'About $percent% chance right now. Saving a bit more, or a later date, would help.';
}

// ------------------------------------------------------------------ money text

/// 125000 -> "₹1,25,000" (Indian grouping: last 3 digits, then pairs).
String rupees(num amount) {
  final whole = amount.round();
  final negative = whole < 0;
  var digits = whole.abs().toString();
  if (digits.length > 3) {
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final pairs = <String>[];
    while (rest.length > 2) {
      pairs.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) pairs.insert(0, rest);
    digits = '${pairs.join(',')},$last3';
  }
  return '${negative ? '-' : ''}₹$digits';
}
