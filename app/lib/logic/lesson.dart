// lesson.dart - plain data classes for lessons, dreams and news cards.
// Each has a fromJson that reads the same JSON the backend uses.

class Quiz {
  Quiz({required this.question, required this.options, required this.answerIndex, this.why = ''});
  final String question;
  final List<String> options;
  final int answerIndex;
  final String why;

  factory Quiz.fromJson(Map<String, dynamic> j) => Quiz(
        question: j['question'] as String,
        options: List<String>.from(j['options'] as List),
        answerIndex: j['answer_index'] as int,
        why: (j['why'] ?? '') as String,
      );
}

class Lesson {
  Lesson({
    required this.id,
    required this.order,
    required this.title,
    required this.simpleWords,
    required this.keywords,
    required this.quiz,
    required this.unlocks,
  });
  final String id;
  final int order;
  final String title;
  final List<String> simpleWords;
  final List<String> keywords;
  final Quiz quiz;
  final String unlocks;

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        id: j['id'] as String,
        order: j['order'] as int,
        title: j['title'] as String,
        simpleWords: List<String>.from(j['simple_words'] as List),
        keywords: List<String>.from(j['keywords'] as List),
        quiz: Quiz.fromJson(j['quiz'] as Map<String, dynamic>),
        unlocks: (j['unlocks'] ?? '') as String,
      );
}

class DreamPart {
  DreamPart(this.name, this.share);
  final String name;
  final double share;
}

class Dream {
  Dream({required this.id, required this.name, required this.parts, required this.finale});
  final String id;
  final String name;
  final List<DreamPart> parts;
  final String finale;

  factory Dream.fromJson(Map<String, dynamic> j) => Dream(
        id: j['id'] as String,
        name: j['name'] as String,
        parts: (j['parts'] as List)
            .map((p) => DreamPart(p['name'] as String, (p['share'] as num).toDouble()))
            .toList(),
        finale: j['finale'] as String,
      );

  /// The part the player is building now, or null when it's all built.
  DreamPart? nextPart(double progress) {
    for (final p in parts) {
      if (progress + 1e-9 < p.share) return p;
    }
    return null;
  }
}

class NewsCard {
  NewsCard({
    required this.id,
    required this.source,
    required this.officialTitle,
    required this.link,
    required this.topic,
    required this.facts,
    required this.summary,
    required this.summaryBy,
    required this.quiz,
    required this.xp,
  });
  final String id;
  final String source;
  final String officialTitle;
  final String link;
  final String topic;
  final List<String> facts;
  final String summary;
  final String summaryBy;
  final Quiz quiz;
  final int xp;

  factory NewsCard.fromJson(Map<String, dynamic> j) => NewsCard(
        id: j['id'] as String,
        source: j['source'] as String,
        officialTitle: j['official_title'] as String,
        link: j['link'] as String,
        topic: j['topic'] as String,
        facts: List<String>.from((j['facts'] ?? []) as List),
        summary: j['summary'] as String,
        summaryBy: j['summary_by'] as String,
        quiz: Quiz.fromJson(j['quiz'] as Map<String, dynamic>),
        xp: (j['xp'] ?? 10) as int,
      );
}
