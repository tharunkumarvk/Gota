// celebration_screen.dart - you did it!
//
// Shows a certificate, a short "before you buy" checklist (so the money is
// spent well), and a button to start the next dream. The finished dream
// goes into your trophy hall.

import 'package:flutter/material.dart';

import '../app_info.dart';
import '../logic/progress_math.dart';
import '../state/game_state.dart';

class CelebrationScreen extends StatelessWidget {
  const CelebrationScreen({super.key, required this.game});
  final GameState game;

  static const checklist = [
    'Compare the price in at least 2 or 3 places.',
    'Ask for the final price with taxes and delivery.',
    'Pay from your savings, not with a new loan.',
    'Keep your safety base untouched.',
    'Keep the bill and warranty card.',
  ];

  @override
  Widget build(BuildContext context) {
    final dream = game.content.dreamById(game.dreamId);
    final weeks = game.deposits.isEmpty ? 0 : weeksBetween(game.deposits.first.date, DateTime.now());
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text('🎉', textAlign: TextAlign.center, style: TextStyle(fontSize: 72)),
            Text('You built your ${game.dreamName}!',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: gold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(dream.finale, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  const Text('CERTIFICATE', style: TextStyle(letterSpacing: 4, color: gold)),
                  const SizedBox(height: 8),
                  Text('Saved ${rupees(game.dreamSaved)} in $weeks weeks', style: const TextStyle(fontSize: 18)),
                  Text('Plus a safety base of ${rupees(game.safetySaved)}'),
                  Text('${game.lessonsDone.length} lessons learned · Level ${game.level}'),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Before you buy', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            for (final item in checklist)
              ListTile(leading: const Icon(Icons.check_box_outline_blank), title: Text(item), dense: true),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                game.startNextDream();
                Navigator.popUntil(context, (route) => route.isFirst);
              },
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18)),
              child: const Text('Start my next dream', style: TextStyle(fontSize: 18)),
            ),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Keep admiring it')),
            if (game.trophies.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Trophy hall: ${game.trophies.join(', ')}', textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}
