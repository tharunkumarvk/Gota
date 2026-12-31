// lessons_screen.dart - the list of lessons, and one lesson with its quiz.
//
// A lesson is 3 short sentences, read aloud if you like, then one question.
// Finishing it gives XP and unlocks a little reward for your dream.

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../app_info.dart';
import '../logic/lesson.dart';
import '../state/game_state.dart';

class LessonsScreen extends StatelessWidget {
  const LessonsScreen({super.key, required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: ListenableBuilder(
        listenable: game,
        builder: (context, _) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('${game.lessonsDone.length} of ${game.content.lessons.length} lessons done',
                  style: const TextStyle(color: Colors.white70)),
            ),
            for (final lesson in game.content.lessons)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: game.lessonsDone.contains(lesson.id) ? mint : Colors.white12,
                  child: game.lessonsDone.contains(lesson.id)
                      ? const Icon(Icons.check, color: night)
                      : Text('${lesson.order}'),
                ),
                title: Text(lesson.title),
                subtitle: Text('Unlocks: ${lesson.unlocks}'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => LessonScreen(game: game, lesson: lesson)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.game, required this.lesson});
  final GameState game;
  final Lesson lesson;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final tts = FlutterTts();
  int? picked; // which quiz answer the player tapped
  int xpGained = 0;

  Lesson get lesson => widget.lesson;

  @override
  void initState() {
    super.initState();
    tts.setLanguage('en-IN'); // Indian English voice, if the phone has one
    tts.setSpeechRate(0.45); // a bit slower than normal, easier to follow
    if (widget.game.readAloud) _readAloud();
  }

  @override
  void dispose() {
    tts.stop();
    super.dispose();
  }

  void _readAloud() => tts.speak('${lesson.title}. ${lesson.simpleWords.join(' ')}');

  void _answer(int index) {
    if (picked != null) return; // one try, then we explain
    final right = index == lesson.quiz.answerIndex;
    setState(() {
      picked = index;
      xpGained = widget.game.finishLesson(lesson.id, quizRight: right);
    });
  }

  @override
  Widget build(BuildContext context) {
    final quiz = lesson.quiz;
    final right = picked == quiz.answerIndex;
    return Scaffold(
      appBar: AppBar(
        title: Text(lesson.title),
        actions: [IconButton(onPressed: _readAloud, icon: const Icon(Icons.volume_up), tooltip: 'Read aloud')],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final sentence in lesson.simpleWords)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(sentence, style: const TextStyle(fontSize: 20, height: 1.4)),
            ),
          const Divider(height: 32),
          Text(quiz.question, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          for (var i = 0; i < quiz.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton(
                onPressed: () => _answer(i),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  backgroundColor: picked == null
                      ? null
                      : i == quiz.answerIndex
                          ? mint.withValues(alpha: 0.25)
                          : i == picked
                              ? Colors.red.withValues(alpha: 0.2)
                              : null,
                ),
                child: Align(alignment: Alignment.centerLeft, child: Text(quiz.options[i], style: const TextStyle(fontSize: 16))),
              ),
            ),
          if (picked != null) ...[
            const SizedBox(height: 8),
            Text(right ? 'Yes, that is right!' : 'Not quite, and that is fine.',
                style: TextStyle(fontSize: 18, color: right ? mint : gold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(quiz.why, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            if (xpGained > 0) Text('+$xpGained XP · Unlocked: ${lesson.unlocks}', style: const TextStyle(color: gold)),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Back to my dream')),
          ],
        ],
      ),
    );
  }
}
