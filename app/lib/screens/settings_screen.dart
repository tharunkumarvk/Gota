// settings_screen.dart - server address, read-aloud, your data.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../app_info.dart';
import '../state/game_state.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.game});
  final GameState game;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final server = TextEditingController(text: widget.game.serverUrl);

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Server address', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Optional. Adds daily news, the forecast scorecard and friendlier coach answers. '
              'Example: http://192.168.1.5:8000 when the backend runs on your laptop.',
              style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          TextField(
            controller: server,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'http://...'),
            onChanged: (value) => game.updateSettings(serverUrl: value),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('Read lessons aloud'),
            value: game.readAloud,
            onChanged: (value) => setState(() => game.updateSettings(readAloud: value)),
          ),
          const Divider(height: 32),
          const Text('Your data', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Your dream, amounts and progress are saved only on this phone. '
              'The server only ever gets the questions you ask the coach.',
              style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Copy all my data'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: game.exportText()));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied. Paste it anywhere to keep a backup.')));
              }
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
            label: const Text('Delete everything', style: TextStyle(color: Colors.redAccent)),
            onPressed: () async {
              final sure = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete everything?'),
                  content: const Text('Your dream, savings record, XP and lessons will be removed from this phone. This cannot be undone.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep it')),
                    FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                  ],
                ),
              );
              if (sure == true) {
                await game.deleteEverything();
                if (context.mounted) Navigator.popUntil(context, (route) => route.isFirst);
              }
            },
          ),
          const Divider(height: 32),
          const Text('$appName 0.1 · for adults (18+) · teaches saving, never gives buy or sell advice, never moves money.',
              style: TextStyle(fontSize: 12, color: Colors.white54)),
        ],
      ),
    );
  }
}
