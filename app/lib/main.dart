// main.dart - where the app starts.
//
// 1. Load the lessons and dreams that ship with the app.
// 2. Load the player's saved game from the phone.
// 3. Show onboarding (first time) or the home screen.

import 'package:flutter/material.dart';

import 'app_info.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/content_repo.dart';
import 'state/game_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // needed before loading files
  final content = await ContentRepo.load();
  final game = GameState(content);
  await game.load();
  runApp(GotaApp(game: game));
}

class GotaApp extends StatelessWidget {
  const GotaApp({super.key, required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: violet, brightness: Brightness.dark, primary: gold),
        scaffoldBackgroundColor: night,
      ),
      // ListenableBuilder redraws when the game state changes, so finishing
      // onboarding switches to the home screen by itself.
      home: ListenableBuilder(
        listenable: game,
        builder: (context, _) => game.onboarded ? HomeScreen(game: game) : OnboardingScreen(game: game),
      ),
    );
  }
}
