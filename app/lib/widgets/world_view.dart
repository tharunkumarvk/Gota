// world_view.dart - shows the 3D dream world (assets/world/world.html).
//
// The world is a web page made with three.js (see app/web3d/). Flutter
// shows it in a WebView and talks to it in two directions:
//
//   Flutter -> world:  runJavaScript("window.DreamWorld.setState({...})")
//   world -> Flutter:  the page calls FlutterWorld.postMessage("{...}")
//
// We send only a window of about 12 stones around the player, because a
// big dream can have thousands of stones and the world shows a few anyway.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';

import '../app_info.dart';
import '../state/game_state.dart';

class WorldView extends StatefulWidget {
  const WorldView({super.key, required this.game, this.onStoneTap, this.onCelebrationDone});

  final GameState game;
  final void Function(int stoneIndex)? onStoneTap;
  final VoidCallback? onCelebrationDone;

  @override
  State<WorldView> createState() => WorldViewState();
}

class WorldViewState extends State<WorldView> {
  late final WebViewController _controller;
  bool _ready = false; // true once the page says it has loaded

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(night)
      ..addJavaScriptChannel('FlutterWorld', onMessageReceived: _onMessage);
    _loadPage();
    widget.game.addListener(_sendState); // redraw the world when the game changes
  }

  Future<void> _loadPage() async {
    final html = await rootBundle.loadString('assets/world/world.html');
    await _controller.loadHtmlString(html);
  }

  @override
  void dispose() {
    widget.game.removeListener(_sendState);
    super.dispose();
  }

  void _onMessage(JavaScriptMessage message) {
    final data = jsonDecode(message.message) as Map<String, dynamic>;
    switch (data['type']) {
      case 'ready':
        _ready = true;
        _sendState();
        break;
      case 'stoneTap':
        widget.onStoneTap?.call(data['index'] as int);
        break;
      case 'celebrationDone':
        widget.onCelebrationDone?.call();
        break;
    }
  }

  /// Build the small JSON the world needs and send it.
  void _sendState() {
    if (!_ready) return;
    final game = widget.game;
    final path = game.path();
    final first = (path.current - 3).clamp(0, path.stones.length);
    final last = (path.current + 9).clamp(0, path.stones.length);
    final window = path.stones.sublist(first, last);
    final state = {
      'dreamId': game.dreamId,
      'color': game.colorHex,
      'progress': game.dreamProgress,
      'safetyProgress': game.safetyProgress,
      'stones': window.map((s) => s.toWorldJson()).toList(),
      'currentIndex': path.current - first,
    };
    _controller.runJavaScript('window.DreamWorld && window.DreamWorld.setState(${jsonEncode(state)});');
  }

  /// Play the finale: confetti and the dream comes alive.
  void celebrate() {
    if (_ready) _controller.runJavaScript('window.DreamWorld && window.DreamWorld.celebrate();');
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _controller);
}
