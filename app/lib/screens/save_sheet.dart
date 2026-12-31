// save_sheet.dart - "I saved some money" in three taps.
//
// Important: the app does NOT move money. You move it yourself (for
// example into your savings account or an RD), then tap here to record it,
// and your dream grows.

import 'package:flutter/material.dart';

import '../app_info.dart';
import '../logic/progress_math.dart';
import '../state/game_state.dart';

Future<SaveResult?> showSaveSheet(BuildContext context, GameState game) {
  return showModalBottomSheet<SaveResult>(
    context: context,
    isScrollControlled: true, // lets the sheet move up above the keyboard
    backgroundColor: night,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => _SaveSheet(game: game),
  );
}

class _SaveSheet extends StatefulWidget {
  const _SaveSheet({required this.game});
  final GameState game;

  @override
  State<_SaveSheet> createState() => _SaveSheetState();
}

class _SaveSheetState extends State<_SaveSheet> {
  final amount = TextEditingController();

  double? get value {
    final v = double.tryParse(amount.text.replaceAll(',', '').trim());
    return (v == null || v <= 0) ? null : v;
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final quick = <double>{10, 50, 100, game.weeklyAmount}.toList()..sort();
    final goesToSafety = game.safetySaved + 0.5 < game.safetyTarget;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('How much did you put aside?', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            goesToSafety
                ? 'This goes into your safety base first.'
                : 'This builds your ${game.dreamName}.',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            children: [
              for (final q in quick)
                ActionChip(
                  label: Text(rupees(q), style: const TextStyle(fontSize: 16)),
                  onPressed: () => setState(() => amount.text = q.round().toString()),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: amount,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 28),
            decoration: const InputDecoration(prefixText: '₹ ', labelText: 'Amount', border: OutlineInputBorder()),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          const Text('Move the money yourself first (to your savings account or RD). '
              'This app only keeps score.', style: TextStyle(fontSize: 12, color: Colors.white54)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: value == null ? null : () => Navigator.pop(context, game.addSaving(value!)),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18)),
            child: const Text('I saved it!', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }
}
