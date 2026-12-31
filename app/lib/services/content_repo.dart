// content_repo.dart - loads the lessons and dreams that ship inside the app.
//
// They are copies of backend/app/content/*.json (a backend test checks the
// copies match), so the app works fully offline.

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../logic/lesson.dart';

class ContentRepo {
  ContentRepo._(this.lessons, this.dreams);

  final List<Lesson> lessons; // sorted by their 'order'
  final List<Dream> dreams;

  static Future<ContentRepo> load() async {
    final lessonText = await rootBundle.loadString('assets/content/lessons.json');
    final dreamText = await rootBundle.loadString('assets/content/dreams.json');
    final lessons = (jsonDecode(lessonText) as List)
        .map((j) => Lesson.fromJson(j as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    final dreams = (jsonDecode(dreamText) as List)
        .map((j) => Dream.fromJson(j as Map<String, dynamic>))
        .toList();
    return ContentRepo._(lessons, dreams);
  }

  Dream dreamById(String id) =>
      dreams.firstWhere((d) => d.id == id, orElse: () => dreams.last);

  Lesson? lessonById(String id) {
    for (final l in lessons) {
      if (l.id == id) return l;
    }
    return null;
  }

  /// Lesson stones walk through the lessons in order, then start again.
  Lesson lessonForStone(int lessonNumber) => lessons[lessonNumber % lessons.length];
}
