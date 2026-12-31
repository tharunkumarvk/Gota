// coach_screen.dart - ask a money question, get a plain answer.
//
// How an answer is found:
//   1. If you ask "which stock should I buy?", the coach says kindly that
//      it can't pick investments (only SEBI-registered advisers may).
//   2. With a server: the server finds the best lesson and a free AI may
//      reword it. Code checks the AI didn't change any number.
//   3. Without a server (or if it's down): the phone finds the best lesson
//      itself and shows its checked words. Always works offline.

import 'package:flutter/material.dart';

import '../app_info.dart';
import '../logic/lesson.dart';
import '../logic/lesson_search.dart';
import '../services/api.dart';
import '../state/game_state.dart';
import 'lessons_screen.dart';

class _Message {
  _Message(this.text, {this.fromPlayer = false, this.lesson, this.note});
  final String text;
  final bool fromPlayer;
  final Lesson? lesson;
  final String? note;
}

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key, required this.game});
  final GameState game;

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final input = TextEditingController();
  final messages = <_Message>[
    _Message('Hi! Ask me anything about saving, safety money, interest, SIPs, insurance, loans or scams.'),
  ];
  bool thinking = false;

  static const pickAnswer = "I can't pick stocks or funds for anyone. Only a SEBI-registered adviser may do that. "
      'What I can do is help you understand risk and time, so you can judge any choice yourself.';

  Future<void> _ask() async {
    final question = input.text.trim();
    if (question.length < 2 || thinking) return;
    input.clear();
    setState(() {
      messages.add(_Message(question, fromPlayer: true));
      thinking = true;
    });

    final reply = await _answer(question);
    if (!mounted) return;
    setState(() {
      messages.add(reply);
      thinking = false;
    });
  }

  Future<_Message> _answer(String question) async {
    final content = widget.game.content;

    // 1. Never pick investments.
    if (asksForAPick(question)) {
      return _Message(pickAnswer, lesson: content.lessonById('risk-and-time'));
    }

    // 2. Try the server (only the question is sent, nothing about you).
    final fromServer = await Api(widget.game.serverUrl).askCoach(question);
    if (fromServer != null) {
      final lessonId = fromServer['lesson_id'] as String?;
      final by = fromServer['answered_by'] as String?;
      return _Message(
        fromServer['answer'] as String,
        lesson: lessonId == null ? null : content.lessonById(lessonId),
        note: by == 'groq' || by == 'cloudflare' ? 'Reworded by a free AI, numbers checked by code' : null,
      );
    }

    // 3. Offline: search the lessons on the phone.
    final result = bestLesson(question, content.lessons);
    if (result.lesson == null || result.score < minScore) {
      return _Message("I don't have a lesson on that yet. Try asking about saving, safety money, "
          'interest, SIPs, insurance, loans or scams.');
    }
    return _Message(result.lesson!.simpleWords.join(' '), lesson: result.lesson, note: 'From the lesson library (offline)');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coach')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [for (final m in messages) _bubble(m), if (thinking) const LinearProgressIndicator()],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      maxLength: 300,
                      decoration: const InputDecoration(hintText: 'Is my money safe in the bank?', counterText: '', border: OutlineInputBorder()),
                      onSubmitted: (_) => _ask(),
                    ),
                  ),
                  IconButton.filled(onPressed: _ask, icon: const Icon(Icons.send)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(_Message m) {
    return Align(
      alignment: m.fromPlayer ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: m.fromPlayer ? violet : Colors.white10,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(m.text, style: const TextStyle(fontSize: 16, height: 1.35)),
            if (m.note != null) Text(m.note!, style: const TextStyle(fontSize: 11, color: Colors.white54)),
            if (m.lesson != null)
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => LessonScreen(game: widget.game, lesson: m.lesson!)),
                ),
                child: Text('Open lesson: ${m.lesson!.title}', style: const TextStyle(color: gold)),
              ),
          ],
        ),
      ),
    );
  }
}
