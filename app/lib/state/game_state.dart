// game_state.dart - everything the app remembers about the player.
//
// It's a ChangeNotifier: when something changes we call notifyListeners()
// and every screen that listens redraws itself. That's the simplest way to
// share state in Flutter, with no extra packages.
//
// It is saved as one JSON text in shared_preferences, which is a small
// key-value store on the phone. Nothing here is sent to any server.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/dream_path.dart';
import '../logic/progress_math.dart';
import '../services/content_repo.dart';

const _storageKey = 'moneyproof_state_v1';

/// One saving the player made.
class Deposit {
  Deposit(this.date, this.amount);
  final DateTime date;
  final double amount;

  Map<String, dynamic> toJson() => {'date': date.toIso8601String(), 'amount': amount};
  factory Deposit.fromJson(Map<String, dynamic> j) =>
      Deposit(DateTime.parse(j['date'] as String), (j['amount'] as num).toDouble());
}

/// What happened after a save, so the screen can celebrate the right thing.
class SaveResult {
  SaveResult({required this.xpGained, required this.partsBuilt, required this.dreamDone, required this.usedShield});
  final int xpGained;
  final List<String> partsBuilt;
  final bool dreamDone;
  final bool usedShield;
}

class GameState extends ChangeNotifier {
  GameState(this.content);

  final ContentRepo content;

  // ----- the plan (chosen in onboarding, can be changed later)
  bool onboarded = false;
  String dreamId = 'bike';
  String dreamName = 'Bike';
  double dreamPrice = 0;
  String colorHex = '#ff5a5f';
  double weeklyAmount = 0;
  double monthlyNeeds = 0; // the safety base's first stage is one month of needs
  DateTime? targetDate;

  // ----- progress
  double safetySaved = 0;
  double dreamSaved = 0;
  List<Deposit> deposits = [];
  Set<String> lessonsDone = {};
  Set<String> newsDone = {};
  int xp = 0;
  int streak = 0;
  int shields = 1; // one free "missed week" cover per month
  String? lastSaveWeek;
  String? shieldMonth; // the month the shield was last refilled, like "2026-12"
  List<String> trophies = []; // names of finished dreams

  // ----- settings
  String serverUrl = '';
  bool readAloud = true;

  // ------------------------------------------------------------ derived values

  double get safetyTarget => monthlyNeeds;
  double get safetyProgress => safetyTarget <= 0 ? 1 : (safetySaved / safetyTarget).clamp(0, 1).toDouble();
  double get dreamProgress => dreamPrice <= 0 ? 0 : (dreamSaved / dreamPrice).clamp(0, 1).toDouble();
  bool get dreamComplete => dreamPrice > 0 && dreamSaved + 0.5 >= dreamPrice;
  int get level => levelFor(xp);

  /// The stepping stones, with done ones ticked, and the next stone's index.
  ({List<Stone> stones, int current}) path() {
    final stones = buildPath(dreamPrice: dreamPrice, weeklyAmount: weeklyAmount, safetyTarget: safetyTarget);
    final current = markProgress(
      stones,
      safetySaved: safetySaved,
      dreamSaved: dreamSaved,
      lessonDone: (n) => lessonsDone.contains(content.lessonForStone(n).id),
    );
    return (stones: stones, current: current);
  }

  /// Rupees saved in each of the last [weeks] weeks, oldest first.
  List<double> weeklyTotals({int weeks = 12}) {
    final now = DateTime.now();
    final totals = <double>[];
    for (var i = weeks - 1; i >= 0; i--) {
      final id = weekId(now.subtract(Duration(days: 7 * i)));
      var sum = 0.0;
      for (final d in deposits) {
        if (weekId(d.date) == id) sum += d.amount;
      }
      totals.add(sum);
    }
    // Only count weeks since the player started, so a new player isn't
    // judged on weeks before they installed the app.
    if (deposits.isEmpty) return [];
    final first = deposits.map((d) => d.date).reduce((a, b) => a.isBefore(b) ? a : b);
    final weeksPlaying = weeksApart(first, now) + 1;
    return totals.sublist(totals.length - weeksPlaying.clamp(1, weeks));
  }

  double? chanceOnTime() {
    if (targetDate == null) return null;
    return goalChance(
      pastWeeklySavings: weeklyTotals(),
      amountLeft: dreamPrice - dreamSaved + (safetyTarget - safetySaved).clamp(0, double.infinity),
      weeksLeft: weeksBetween(DateTime.now(), targetDate!),
    );
  }

  /// True when the player skipped at least one whole week since saving.
  bool get missedAWeek {
    if (lastSaveWeek == null || !onboarded || dreamComplete) return false;
    final now = DateTime.now();
    if (lastSaveWeek == weekId(now)) return false; // saved or re-planned this week
    final last = deposits.isEmpty ? null : deposits.last.date;
    if (last == null) return false;
    return weeksApart(last, now) >= 2;
  }

  // ------------------------------------------------------------ actions

  void finishOnboarding({
    required String dreamId,
    required String dreamName,
    required double price,
    required double weekly,
    required double monthlyNeeds,
    required String colorHex,
    DateTime? targetDate,
  }) {
    this.dreamId = dreamId;
    this.dreamName = dreamName;
    dreamPrice = price;
    weeklyAmount = weekly;
    this.monthlyNeeds = monthlyNeeds;
    this.colorHex = colorHex;
    this.targetDate = targetDate;
    dreamSaved = 0;
    onboarded = true;
    _saveAndNotify();
  }

  /// The player put money aside. Safety base first, then the dream.
  SaveResult addSaving(double amount, {DateTime? when}) {
    final now = when ?? DateTime.now();
    final partsBefore = _builtPartNames();
    final checkpointsBefore = _checkpointsDone();

    // Refill the shield once a month.
    final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    if (shieldMonth != month) {
      shields = 1;
      shieldMonth = month;
    }

    // Streak.
    final lastDate = deposits.isEmpty ? null : deposits.last.date;
    final streakResult = updateStreak(
      streak: streak,
      shields: shields,
      weeksSinceLastSave: lastDate == null ? null : weeksApart(lastDate, now),
    );
    streak = streakResult.streak;
    shields = streakResult.shields;
    lastSaveWeek = weekId(now);

    // Split the money: safety base first.
    var left = amount;
    final safetyRoom = (safetyTarget - safetySaved).clamp(0, double.infinity).toDouble();
    final toSafety = left < safetyRoom ? left : safetyRoom;
    safetySaved += toSafety;
    left -= toSafety;
    dreamSaved += left;
    deposits.add(Deposit(now, amount));

    // XP.
    var gained = xpSave;
    gained += (_checkpointsDone() - checkpointsBefore) * xpCheckpoint;
    final done = dreamComplete;
    if (done) gained += xpDream;
    xp += gained;

    final newParts = _builtPartNames().where((p) => !partsBefore.contains(p)).toList();
    _saveAndNotify();
    return SaveResult(xpGained: gained, partsBuilt: newParts, dreamDone: done, usedShield: streakResult.usedShield);
  }

  /// Returns the XP gained (0 if the lesson was already done).
  int finishLesson(String lessonId, {required bool quizRight}) {
    if (lessonsDone.contains(lessonId)) return 0;
    lessonsDone.add(lessonId);
    final gained = xpLesson + (quizRight ? xpQuizRight : 0);
    xp += gained;
    _saveAndNotify();
    return gained;
  }

  int finishNews(String cardId, int cardXp) {
    if (newsDone.contains(cardId)) return 0;
    newsDone.add(cardId);
    xp += cardXp;
    _saveAndNotify();
    return cardXp;
  }

  void replan(String choice) {
    weeklyAmount = replanWeeklyAmount(weeklyAmount, choice);
    // Pretend they saved "this week" so the question isn't asked again at once.
    lastSaveWeek = weekId(DateTime.now());
    _saveAndNotify();
  }

  /// After the celebration: keep the trophy and start a new dream.
  void startNextDream() {
    trophies.add(dreamName);
    dreamSaved = 0;
    onboarded = false; // onboarding asks for the next dream
    _saveAndNotify();
  }

  void updateSettings({String? serverUrl, bool? readAloud}) {
    if (serverUrl != null) this.serverUrl = serverUrl.trim();
    if (readAloud != null) this.readAloud = readAloud;
    _saveAndNotify();
  }

  /// Wipe everything from this phone.
  Future<void> deleteEverything() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    onboarded = false;
    dreamPrice = 0;
    weeklyAmount = 0;
    monthlyNeeds = 0;
    targetDate = null;
    safetySaved = 0;
    dreamSaved = 0;
    deposits = [];
    lessonsDone = {};
    newsDone = {};
    xp = 0;
    streak = 0;
    shields = 1;
    lastSaveWeek = null;
    shieldMonth = null;
    trophies = [];
    notifyListeners();
  }

  // ------------------------------------------------------------ helpers

  List<String> _builtPartNames() {
    final dream = content.dreamById(dreamId);
    return dream.parts.where((p) => dreamProgress + 1e-9 >= p.share).map((p) => p.name).toList();
  }

  int _checkpointsDone() => path().stones.where((s) => s.type == 'checkpoint' && s.done).length;

  // ------------------------------------------------------------ saving to the phone

  Map<String, dynamic> toJson() => {
        'onboarded': onboarded,
        'dreamId': dreamId,
        'dreamName': dreamName,
        'dreamPrice': dreamPrice,
        'colorHex': colorHex,
        'weeklyAmount': weeklyAmount,
        'monthlyNeeds': monthlyNeeds,
        'targetDate': targetDate?.toIso8601String(),
        'safetySaved': safetySaved,
        'dreamSaved': dreamSaved,
        'deposits': deposits.map((d) => d.toJson()).toList(),
        'lessonsDone': lessonsDone.toList(),
        'newsDone': newsDone.toList(),
        'xp': xp,
        'streak': streak,
        'shields': shields,
        'lastSaveWeek': lastSaveWeek,
        'shieldMonth': shieldMonth,
        'trophies': trophies,
        'serverUrl': serverUrl,
        'readAloud': readAloud,
      };

  void _fromJson(Map<String, dynamic> j) {
    onboarded = (j['onboarded'] ?? false) as bool;
    dreamId = (j['dreamId'] ?? 'bike') as String;
    dreamName = (j['dreamName'] ?? 'Bike') as String;
    dreamPrice = ((j['dreamPrice'] ?? 0) as num).toDouble();
    colorHex = (j['colorHex'] ?? '#ff5a5f') as String;
    weeklyAmount = ((j['weeklyAmount'] ?? 0) as num).toDouble();
    monthlyNeeds = ((j['monthlyNeeds'] ?? 0) as num).toDouble();
    targetDate = j['targetDate'] == null ? null : DateTime.parse(j['targetDate'] as String);
    safetySaved = ((j['safetySaved'] ?? 0) as num).toDouble();
    dreamSaved = ((j['dreamSaved'] ?? 0) as num).toDouble();
    deposits = ((j['deposits'] ?? []) as List).map((d) => Deposit.fromJson(d as Map<String, dynamic>)).toList();
    lessonsDone = Set<String>.from((j['lessonsDone'] ?? []) as List);
    newsDone = Set<String>.from((j['newsDone'] ?? []) as List);
    xp = (j['xp'] ?? 0) as int;
    streak = (j['streak'] ?? 0) as int;
    shields = (j['shields'] ?? 1) as int;
    lastSaveWeek = j['lastSaveWeek'] as String?;
    shieldMonth = j['shieldMonth'] as String?;
    trophies = List<String>.from((j['trophies'] ?? []) as List);
    serverUrl = (j['serverUrl'] ?? '') as String;
    readAloud = (j['readAloud'] ?? true) as bool;
  }

  /// Load the saved game, if there is one.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_storageKey);
    if (text != null) {
      try {
        _fromJson(jsonDecode(text) as Map<String, dynamic>);
      } catch (_) {
        // A broken save shouldn't crash the app; start fresh instead.
      }
    }
    notifyListeners();
  }

  /// A copy of all the player's data as text, for the "export" button.
  String exportText() => const JsonEncoder.withIndent('  ').convert(toJson());

  Future<void> _saveAndNotify() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(toJson()));
  }
}
