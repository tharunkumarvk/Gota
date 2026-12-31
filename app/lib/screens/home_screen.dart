// home_screen.dart - the 3D world with everything you need on top of it.
//
//   top:    level, XP bar, weekly streak, safety base and dream progress
//   middle: the 3D world (drag to spin, tap a stone)
//   bottom: the next step card, the big Save button, and the menu

import 'package:flutter/material.dart';

import '../app_info.dart';
import '../logic/dream_path.dart';
import '../logic/progress_math.dart';
import '../state/game_state.dart';
import '../widgets/world_view.dart';
import 'celebration_screen.dart';
import 'coach_screen.dart';
import 'lessons_screen.dart';
import 'news_screen.dart';
import 'save_sheet.dart';
import 'scores_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.game});
  final GameState game;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final worldKey = GlobalKey<WorldViewState>();
  bool _askedAboutMissedWeek = false;

  GameState get game => widget.game;

  @override
  void initState() {
    super.initState();
    // After the first frame, gently ask about a missed week (if any).
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAskReplan());
  }

  Future<void> _maybeAskReplan() async {
    if (_askedAboutMissedWeek || !game.missedAWeek) return;
    _askedAboutMissedWeek = true;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Welcome back!'),
        content: Text('Busy weeks happen. Want to carry on with smaller steps, '
            'or keep ${rupees(game.weeklyAmount)} a week and finish a bit later?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, 'later'), child: const Text('Finish later')),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'smaller'),
            child: Text('Smaller steps (${rupees(replanWeeklyAmount(game.weeklyAmount, 'smaller'))})'),
          ),
        ],
      ),
    );
    if (choice != null) game.replan(choice);
  }

  Future<void> _openSave() async {
    final result = await showSaveSheet(context, game);
    if (result == null || !mounted) return;
    final built = result.partsBuilt.isEmpty ? '' : ' ${result.partsBuilt.join(', ')} built!';
    final shield = result.usedShield ? ' Your shield saved your streak.' : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('+${result.xpGained} XP.$built$shield'), duration: const Duration(seconds: 3)),
    );
    if (result.dreamDone) worldKey.currentState?.celebrate();
  }

  void _openNextStone(Stone? stone) {
    if (stone == null) return;
    if (stone.type == 'lesson') {
      final lesson = game.content.lessonForStone(stone.lessonNumber);
      Navigator.push(context, MaterialPageRoute(builder: (_) => LessonScreen(game: game, lesson: lesson)));
    } else {
      _openSave();
    }
  }

  void _openCelebration() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => CelebrationScreen(game: game)));
  }

  void _go(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // The 3D world fills the screen.
          Positioned.fill(
            child: WorldView(
              key: worldKey,
              game: game,
              onStoneTap: (_) => _openNextStone(_nextStone()),
              onCelebrationDone: _openCelebration,
            ),
          ),
          // Everything else floats on top, redrawn when the game changes.
          SafeArea(
            child: ListenableBuilder(
              listenable: game,
              builder: (context, _) => Column(
                children: [
                  _topBar(context),
                  const Spacer(),
                  _nextStepCard(context),
                  _menu(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Stone? _nextStone() {
    final path = game.path();
    return path.current < path.stones.length ? path.stones[path.current] : null;
  }

  Widget _glass({required Widget child, EdgeInsets margin = const EdgeInsets.all(12)}) => Container(
        margin: margin,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: night.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white12),
        ),
        child: child,
      );

  Widget _topBar(BuildContext context) {
    return _glass(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(backgroundColor: gold, child: Text('${game.level}', style: const TextStyle(color: night, fontWeight: FontWeight.bold))),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Level ${game.level}  ·  ${game.xp} XP', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(value: xpIntoLevel(game.xp) / 100, color: gold, minHeight: 6, borderRadius: BorderRadius.circular(3)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text('🔥 ${game.streak}', style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 6),
              Text('🛡️ ${game.shields}', style: const TextStyle(fontSize: 18)),
            ],
          ),
          const SizedBox(height: 10),
          _bar('Safety base', game.safetySaved, game.safetyTarget, mint),
          const SizedBox(height: 6),
          _bar(game.dreamName, game.dreamSaved, game.dreamPrice, colorFromHex(game.colorHex)),
        ],
      ),
    );
  }

  Widget _bar(String label, double saved, double target, Color color) {
    final double value = target <= 0 ? 1.0 : (saved / target).clamp(0.0, 1.0).toDouble();
    return Row(
      children: [
        SizedBox(width: 92, child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
        Expanded(child: LinearProgressIndicator(value: value, color: color, minHeight: 8, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 8),
        Text('${rupees(saved)} / ${rupees(target)}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
      ],
    );
  }

  Widget _nextStepCard(BuildContext context) {
    final stone = _nextStone();
    final dream = game.content.dreamById(game.dreamId);
    String text;
    String button = 'Save';
    IconData icon = Icons.savings;
    if (game.dreamComplete) {
      text = 'Your ${game.dreamName} is complete!';
      button = 'Celebrate';
      icon = Icons.celebration;
    } else if (stone == null) {
      text = 'Save to keep building.';
    } else if (stone.type == 'safety') {
      text = 'Fill your safety base: save ${rupees(stone.amount)}';
    } else if (stone.type == 'lesson') {
      text = 'Learn: ${game.content.lessonForStone(stone.lessonNumber).title}';
      button = 'Learn';
      icon = Icons.menu_book;
    } else {
      final part = dream.nextPart(game.dreamProgress);
      text = 'Save ${rupees(stone.amount)} to build ${part == null ? 'your dream' : 'the ${part.name.toLowerCase()}'}';
    }

    return _glass(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: game.dreamComplete ? _openCelebration : () => _openNextStone(stone),
            icon: Icon(icon),
            label: Text(button),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16)),
          ),
        ],
      ),
    );
  }

  Widget _menu() {
    Widget item(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon), Text(label, style: const TextStyle(fontSize: 12))]),
            ),
          ),
        );
    return _glass(
      child: Row(
        children: [
          item(Icons.add_circle, 'Save', _openSave),
          item(Icons.menu_book, 'Learn', () => _go(LessonsScreen(game: game))),
          item(Icons.newspaper, 'News', () => _go(NewsScreen(game: game))),
          item(Icons.chat_bubble, 'Coach', () => _go(CoachScreen(game: game))),
          item(Icons.emoji_events, 'Scores', () => _go(ScoresScreen(game: game))),
          item(Icons.settings, 'Settings', () => _go(SettingsScreen(game: game))),
        ],
      ),
    );
  }
}
