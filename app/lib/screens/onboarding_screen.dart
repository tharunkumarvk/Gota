// onboarding_screen.dart - the first few questions, one per page.
//
//   1. Welcome (and a note that the app is for adults, 18+)
//   2. Pick a dream
//   3. What it costs
//   4. How much you can save each week, and by when (optional)
//   5. Your safety base: one month of needs, saved first
//   6. Pick a colour, and go!
//
// Every page has one question and one big button, so nobody gets lost.

import 'package:flutter/material.dart';

import '../app_info.dart';
import '../logic/lesson.dart';
import '../logic/progress_math.dart';
import '../state/game_state.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.game});
  final GameState game;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0;
  Dream? dream;
  final customName = TextEditingController();
  final price = TextEditingController();
  final weekly = TextEditingController();
  final needs = TextEditingController();
  DateTime? targetDate;
  String color = dreamColors.first;

  bool get isNextDream => widget.game.trophies.isNotEmpty;

  /// "1,25,000" or "125000" -> 125000. Returns null if it isn't a number.
  double? _amount(TextEditingController c) {
    final value = double.tryParse(c.text.replaceAll(',', '').replaceAll('₹', '').trim());
    return (value == null || value <= 0) ? null : value;
  }

  @override
  void initState() {
    super.initState();
    // On a second dream, the safety base is already known: keep it.
    if (widget.game.monthlyNeeds > 0) needs.text = widget.game.monthlyNeeds.round().toString();
    if (isNextDream) step = 1;
  }

  bool get canGoOn {
    switch (step) {
      case 1:
        return dream != null && (dream!.id != 'custom' || customName.text.trim().isNotEmpty);
      case 2:
        return _amount(price) != null;
      case 3:
        return _amount(weekly) != null;
      case 4:
        return _amount(needs) != null;
      default:
        return true;
    }
  }

  void _next() {
    if (step < 5) {
      setState(() => step++);
      return;
    }
    final chosen = dream!;
    widget.game.finishOnboarding(
      dreamId: chosen.id,
      dreamName: chosen.id == 'custom' ? customName.text.trim() : chosen.name,
      price: _amount(price)!,
      weekly: _amount(weekly)!,
      monthlyNeeds: _amount(needs)!,
      colorHex: color,
      targetDate: targetDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(value: (step + 1) / 6, color: gold),
              const SizedBox(height: 24),
              Expanded(child: SingleChildScrollView(child: _page(context))),
              Row(
                children: [
                  if (step > (isNextDream ? 1 : 0))
                    TextButton(onPressed: () => setState(() => step--), child: const Text('Back')),
                  const Spacer(),
                  FilledButton(
                    onPressed: canGoOn ? _next : null,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
                    child: Text(step == 5 ? 'Start building!' : 'Next'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _title(String text) =>
      Text(text, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold));

  Widget _hint(String text) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 16),
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white70)),
      );

  Widget _rupeeField(TextEditingController c, String label) => TextField(
        controller: c,
        keyboardType: TextInputType.number,
        style: const TextStyle(fontSize: 28),
        decoration: InputDecoration(prefixText: '₹ ', labelText: label, border: const OutlineInputBorder()),
        onChanged: (_) => setState(() {}),
      );

  Widget _page(BuildContext context) {
    switch (step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(appName, style: Theme.of(context).textTheme.displayMedium?.copyWith(color: gold, fontWeight: FontWeight.bold)),
            _hint(appTagline),
            _title('Pick a dream. Save a little each week. Watch it get built in 3D.'),
            _hint('Every time you save, a new piece of your dream appears. Short lessons '
                'along the way teach you how money works, in plain words.'),
            _hint('This app is for adults (18+). It teaches saving and money basics. '
                'It never tells you what to buy or sell, and it never touches your money: '
                'you keep your savings in your own bank. Your numbers stay on this phone.'),
          ],
        );
      case 1:
        final dreams = widget.game.content.dreams;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title(isNextDream ? 'What is your next dream?' : 'What is your dream?'),
            _hint('Pick one. You can save for anything.'),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final d in dreams)
                  ChoiceChip(
                    label: Text(d.id == 'custom' ? 'Something else' : d.name, style: const TextStyle(fontSize: 18)),
                    selected: dream?.id == d.id,
                    onSelected: (_) => setState(() => dream = d),
                  ),
              ],
            ),
            if (dream?.id == 'custom') ...[
              const SizedBox(height: 16),
              TextField(
                controller: customName,
                decoration: const InputDecoration(labelText: 'What is it called?', border: OutlineInputBorder()),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('How much does it cost?'),
            _hint('A rough price is fine. You can change it later.'),
            _rupeeField(price, 'Price'),
          ],
        );
      case 3:
        final p = _amount(price) ?? 0;
        final w = _amount(weekly);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('How much can you save each week?'),
            _hint('Start small. Even ₹50 a week counts. You can save more on good weeks.'),
            _rupeeField(weekly, 'Each week'),
            if (w != null) _hint('That is about ${(p / w).ceil()} weeks of saving for the dream.'),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.event),
              label: Text(targetDate == null
                  ? 'Want it by a date? (optional)'
                  : 'By ${targetDate!.day}/${targetDate!.month}/${targetDate!.year}'),
              onPressed: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  firstDate: now.add(const Duration(days: 7)),
                  lastDate: DateTime(now.year + 30),
                  initialDate: now.add(const Duration(days: 365)),
                );
                if (picked != null) setState(() => targetDate = picked);
              },
            ),
          ],
        );
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('First, your safety base'),
            _hint('Your dream sits on a safety base: money for surprises, like a phone repair '
                'or a doctor visit. Your first savings fill it up, then the dream starts.'),
            _hint('How much do you spend in a normal month on needs (rent, food, travel, bills)?'),
            _rupeeField(needs, 'One month of needs'),
            if (_amount(needs) != null)
              _hint('Your safety base is ${rupees(_amount(needs)!)}. '
                  'Keep this money in a savings account, where you can reach it any day.'),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('Pick a colour for your ${dream?.id == 'custom' ? customName.text.trim() : dream?.name ?? 'dream'}'),
            _hint('It shows on your dream in the 3D world.'),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final hex in dreamColors)
                  GestureDetector(
                    onTap: () => setState(() => color = hex),
                    child: CircleAvatar(
                      radius: 26,
                      backgroundColor: color == hex ? gold : Colors.white24,
                      child: CircleAvatar(radius: 22, backgroundColor: colorFromHex(hex)),
                    ),
                  ),
              ],
            ),
          ],
        );
    }
  }
}
