import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui/screens/welcome_splash_screen.dart';

void main() {
  runApp(
    const ProviderScope(
      child: SplitSplitApp(),
    ),
  );
}

/// Root application widget for SplitSplit (RoomSplit).
/// Owned by Member 1 (Komil Qodirov).
class SplitSplitApp extends StatelessWidget {
  const SplitSplitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SplitSplit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const WelcomeSplashScreen(),
    );
  }
}
