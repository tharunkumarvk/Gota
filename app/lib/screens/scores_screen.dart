// scores_screen.dart - two honest numbers.
//
// 1. YOUR plan: "Will I reach my dream on time?" worked out on the phone
//    from your own past weeks (see goalChance in progress_math.dart).
// 2. THE APP'S track record: every week the app makes a public forecast
//    ("Will the Nifty 50 index fund be higher in 30 days?") and later
//    grades itself. This screen shows how good those guesses have been,
//    compared with simply saying 50% every time.

import 'package:flutter/material.dart';

import '../app_info.dart';
import '../logic/progress_math.dart';
import '../services/api.dart';
import '../state/game_state.dart';

class ScoresScreen extends StatefulWidget {
  const ScoresScreen({super.key, required this.game});
  final GameState game;

  @override
  State<ScoresScreen> createState() => _ScoresScreenState();
}

class _ScoresScreenState extends State<ScoresScreen> {
  Map<String, dynamic>? scorecard;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    Api(widget.game.serverUrl).scorecard().then((value) {
      if (mounted) {
        setState(() {
          scorecard = value;
          loading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final chance = game.chanceOnTime();
    return Scaffold(
      appBar: AppBar(title: const Text('Scores')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section('Your dream', [
            Text('${rupees(game.dreamSaved)} of ${rupees(game.dreamPrice)} saved for your ${game.dreamName}.'),
            const SizedBox(height: 6),
            Text(game.targetDate == null
                ? 'Add a target date in onboarding next time to see your chances.'
                : chanceInWords(chance)),
            const SizedBox(height: 6),
            Text('Weekly streak: ${game.streak} · Trophies: ${game.trophies.length}'),
          ]),
          _section("The app's own forecasts", _forecastLines()),
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Forecasts here are a public test of honesty, not advice. The app never tells anyone what to buy or sell.',
              style: TextStyle(fontSize: 12, color: Colors.white54),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _forecastLines() {
    if (loading) return [const LinearProgressIndicator()];
    if (scorecard == null) {
      return [const Text('Needs the server. Add its address in Settings to see the track record.')];
    }
    final ok = scorecard!['ledger_ok'] == true;
    final lines = (scorecard!['lines'] as List).cast<Map<String, dynamic>>();
    return [
      Row(children: [
        Icon(ok ? Icons.verified : Icons.warning, color: ok ? mint : Colors.red),
        const SizedBox(width: 8),
        Expanded(child: Text(ok ? 'Ledger checked: no forecast was changed after it was made.' : 'Warning: the ledger failed its check.')),
      ]),
      const SizedBox(height: 10),
      if (lines.isEmpty) const Text('No forecasts have been graded yet. The first one is graded 30 days after it is made.'),
      for (final line in lines) ...[
        Text('Trust level: ${line['trust_level']}', style: const TextStyle(fontWeight: FontWeight.bold, color: gold)),
        Text('Graded so far: ${line['graded']}'),
        if (line['skill'] != null)
          Text((line['skill'] as num) > 0
              ? 'Better than a coin flip (skill ${((line['skill'] as num) * 100).round()}%).'
              : 'Not better than a coin flip yet.'),
        const SizedBox(height: 8),
      ],
    ];
  }

  Widget _section(String title, List<Widget> children) => Card(
        margin: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ...children,
          ]),
        ),
      );
}
