// news_screen.dart - today's money news, as 5 small cards.
//
// The cards come from RBI, SEBI and PIB (official government sources),
// collected by the daily job on the backend. Each card has:
//   - a beginner summary (checked by code) or the official title
//   - the numbers and dates pulled out by plain code
//   - one quick question for XP
//   - a button to read the official page yourself

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_info.dart';
import '../logic/lesson.dart';
import '../services/api.dart';
import '../state/game_state.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key, required this.game});
  final GameState game;

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  List<NewsCard>? cards;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final result = await Api(widget.game.serverUrl).news(limit: 5);
    if (!mounted) return;
    setState(() {
      cards = result;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Money news')),
      body: RefreshIndicator(onRefresh: _load, child: _body()),
    );
  }

  Widget _body() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (cards == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.wifi_off, size: 48),
          const SizedBox(height: 12),
          Text(
            widget.game.serverUrl.isEmpty
                ? 'News needs the $appName server. Add its address in Settings.'
                : 'Could not reach the server. Pull down to try again.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
        ],
      );
    }
    if (cards!.isEmpty) {
      return ListView(children: const [Padding(padding: EdgeInsets.all(24), child: Text('No new cards today. Check back tomorrow!'))]);
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [for (final card in cards!) _NewsCardView(card: card, game: widget.game)],
    );
  }
}

class _NewsCardView extends StatefulWidget {
  const _NewsCardView({required this.card, required this.game});
  final NewsCard card;
  final GameState game;

  @override
  State<_NewsCardView> createState() => _NewsCardViewState();
}

class _NewsCardViewState extends State<_NewsCardView> {
  int? picked;

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final done = widget.game.newsDone.contains(card.id);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Chip(label: Text(card.source)),
                const SizedBox(width: 8),
                Chip(label: Text(card.topic.replaceAll('_', ' '))),
                const Spacer(),
                if (done) const Icon(Icons.check_circle, color: mint),
              ],
            ),
            const SizedBox(height: 8),
            Text(card.summary, style: const TextStyle(fontSize: 17, height: 1.35)),
            if (card.summaryBy == 'official_title')
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('(official title, word for word)', style: TextStyle(fontSize: 12, color: Colors.white54)),
              ),
            if (card.facts.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(spacing: 6, children: [for (final f in card.facts) Chip(label: Text(f), backgroundColor: violet)]),
            ],
            const Divider(height: 24),
            Text(card.quiz.question, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < card.quiz.options.length; i++)
                  ChoiceChip(
                    label: Text(card.quiz.options[i]),
                    selected: picked == i,
                    selectedColor: i == card.quiz.answerIndex ? mint.withValues(alpha: 0.4) : Colors.red.withValues(alpha: 0.3),
                    onSelected: picked != null
                        ? null
                        : (_) {
                            setState(() => picked = i);
                            if (i == card.quiz.answerIndex) {
                              final xp = widget.game.finishNews(card.id, card.xp);
                              if (xp > 0) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('+$xp XP')));
                              }
                            }
                          },
                  ),
              ],
            ),
            if (picked != null && picked != card.quiz.answerIndex)
              Text('The answer is ${card.quiz.options[card.quiz.answerIndex]}.', style: const TextStyle(color: gold)),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Icons.open_in_new),
                label: Text('Read it on ${card.source}'),
                onPressed: () => launchUrl(Uri.parse(card.link), mode: LaunchMode.externalApplication),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
