// logic_test.dart - tests for the plain-Dart logic (no phone needed).
// Run with:  flutter test

import 'package:flutter_test/flutter_test.dart';
import 'package:moneyproof/logic/dream_path.dart';
import 'package:moneyproof/logic/lesson.dart';
import 'package:moneyproof/logic/lesson_search.dart';
import 'package:moneyproof/logic/progress_math.dart';

void main() {
  group('dream path', () {
    test('safety stones come first, then saving, lessons and a finale', () {
      final stones = buildPath(dreamPrice: 1000, weeklyAmount: 100, safetyTarget: 200);
      expect(stones.take(2).every((s) => s.type == 'safety'), isTrue);
      expect(stones.where((s) => s.type == 'saving').length, 10);
      expect(stones.where((s) => s.type == 'lesson').length, 3); // after saving stones 3, 6 and 9
      expect(stones.where((s) => s.type == 'checkpoint').length, 3);
      expect(stones.last.type, 'finale');
    });

    test('the last saving stone is only what is left', () {
      final stones = buildPath(dreamPrice: 250, weeklyAmount: 100, safetyTarget: 0);
      final saving = stones.where((s) => s.type == 'saving').map((s) => s.amount).toList();
      expect(saving, [100, 100, 50]);
    });

    test('progress ticks stones from the money saved', () {
      final stones = buildPath(dreamPrice: 300, weeklyAmount: 100, safetyTarget: 100);
      final next = markProgress(stones, safetySaved: 100, dreamSaved: 100, lessonDone: (_) => false);
      expect(stones[0].done, isTrue); // safety
      expect(stones[1].done, isTrue); // first saving stone
      expect(stones[next].type, 'saving');
    });

    test('a smaller re-plan halves the step but never below 10', () {
      expect(replanWeeklyAmount(500, 'smaller'), 250);
      expect(replanWeeklyAmount(15, 'smaller'), 10);
      expect(replanWeeklyAmount(500, 'later'), 500);
    });
  });

  group('progress maths', () {
    test('levels and rupees', () {
      expect(levelFor(0), 1);
      expect(levelFor(250), 3);
      expect(rupees(125000), '₹1,25,000');
      expect(rupees(999), '₹999');
      expect(rupees(10000000), '₹1,00,00,000');
    });

    test('ISO week labels', () {
      expect(weekId(DateTime(2026, 12, 31)), '2026-W53');
      expect(weekId(DateTime(2027, 1, 4)), '2027-W01');
    });

    test('weeks apart counts calendar weeks', () {
      expect(weeksApart(DateTime(2026, 12, 28), DateTime(2027, 1, 3)), 0); // same Monday-to-Sunday week
      expect(weeksApart(DateTime(2026, 12, 28), DateTime(2027, 1, 10)), 1);
      expect(weeksApart(DateTime(2026, 12, 28), DateTime(2027, 1, 11)), 2);
    });

    test('a shield covers one missed week', () {
      final r = updateStreak(streak: 5, shields: 1, weeksSinceLastSave: 2);
      expect(r.streak, 6);
      expect(r.shields, 0);
      expect(r.usedShield, isTrue);
      expect(updateStreak(streak: 5, shields: 0, weeksSinceLastSave: 2).streak, 1);
    });

    test('goal chance needs 4 weeks of history', () {
      expect(goalChance(pastWeeklySavings: [100, 100], amountLeft: 500, weeksLeft: 10), isNull);
      expect(goalChance(pastWeeklySavings: [100, 100, 100, 100], amountLeft: 500, weeksLeft: 10, seed: 1), 1.0);
      expect(goalChance(pastWeeklySavings: [100, 100, 100, 100], amountLeft: 5000, weeksLeft: 10, seed: 1), 0.0);
    });
  });

  group('offline coach', () {
    final lessons = [
      Lesson(
        id: 'safety-money',
        order: 1,
        title: 'Your safety money',
        simpleWords: ['Keep money for emergencies.'],
        keywords: ['emergency', 'fund'],
        quiz: Quiz(question: 'q', options: ['a', 'b'], answerIndex: 0),
        unlocks: '',
      ),
      Lesson(
        id: 'sip',
        order: 2,
        title: 'What is a SIP?',
        simpleWords: ['A SIP puts a fixed amount into a fund every month.'],
        keywords: ['sip', 'fund', 'monthly'],
        quiz: Quiz(question: 'q', options: ['a', 'b'], answerIndex: 0),
        unlocks: '',
      ),
    ];

    test('finds the right lesson', () {
      expect(bestLesson('How big should my emergency fund be?', lessons).lesson?.id, 'safety-money');
      expect(bestLesson('how does a sip work', lessons).lesson?.id, 'sip');
    });

    test('never picks investments', () {
      expect(asksForAPick('Which stock should I buy?'), isTrue);
      expect(asksForAPick('What is a stock?'), isFalse);
    });
  });
}
