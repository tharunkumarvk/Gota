// lesson_search.dart - the coach that works with no internet.
//
// It is a tiny search engine over our checked lessons, the same idea as
// backend/app/services/coach.py:
//   1. Break the question into words and drop filler words ("the", "is").
//   2. Score each lesson by the words it shares with the question.
//      Rare words count more: "emergency" is in few lessons, so it says a
//      lot; "money" is in many, so it says little. (Search engines call
//      this "IDF".) Title words get a 50% bonus.
//   3. The best lesson wins, if its score is high enough to trust.

import 'lesson.dart';

const Set<String> stopWords = {
  'a', 'an', 'the', 'is', 'are', 'am', 'i', 'me', 'my', 'to', 'of', 'in', 'on',
  'for', 'and', 'or', 'what', 'how', 'why', 'do', 'does', 'can', 'should', 'it',
  'this', 'that', 'with', 'be', 'much', 'many', 'any', 'about', 'you', 'your',
  'need', 'get', 'use', 'know', 'tell',
};

const double minScore = 0.3;

Set<String> wordsOf(String text) {
  return RegExp(r'[a-z0-9]+')
      .allMatches(text.toLowerCase())
      .map((m) => m.group(0)!)
      .where((w) => !stopWords.contains(w))
      .toSet();
}

/// Does the question ask us to pick an investment? We never do that.
bool asksForAPick(String question) {
  final q = question.toLowerCase();
  final pickWords = RegExp(r'\b(which|best|should i buy|should i sell|tip|tips)\b');
  final thingWords = RegExp(r'\b(stock|stocks|share|shares|fund|funds|crypto|ipo|coin)\b');
  return pickWords.hasMatch(q) && thingWords.hasMatch(q);
}

class SearchResult {
  SearchResult(this.lesson, this.score);
  final Lesson? lesson;
  final double score;
}

SearchResult bestLesson(String question, List<Lesson> lessons) {
  final asked = wordsOf(question);
  final lessonWords = <String, Set<String>>{};
  for (final lesson in lessons) {
    final words = wordsOf(lesson.title);
    for (final k in lesson.keywords) {
      words.addAll(wordsOf(k));
    }
    lessonWords[lesson.id] = words;
  }

  // How many lessons use each word?
  final usedBy = <String, int>{};
  for (final words in lessonWords.values) {
    for (final w in words) {
      usedBy[w] = (usedBy[w] ?? 0) + 1;
    }
  }

  Lesson? best;
  var bestScore = 0.0;
  for (final lesson in lessons) {
    final titleWords = wordsOf(lesson.title);
    var score = 0.0;
    for (final w in asked.intersection(lessonWords[lesson.id]!)) {
      final weight = 1 / usedBy[w]!;
      score += weight * (titleWords.contains(w) ? 1.5 : 1.0);
    }
    if (score > bestScore) {
      best = lesson;
      bestScore = score;
    }
  }
  return SearchResult(best, bestScore);
}
