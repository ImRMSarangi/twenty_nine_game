import 'package:flutter/material.dart';
import 'screens/game_screen.dart';

void main() {
  runApp(const TwentyNineGame());
}

class TwentyNineGame extends StatelessWidget {
  const TwentyNineGame({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Twenty Nine',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B5E20),
          brightness: Brightness.light,
        ),
        fontFamily: 'Lora',
        textTheme: const TextTheme(
          displayLarge: TextStyle(fontFamily: 'Lora', fontWeight: FontWeight.bold),
          displayMedium: TextStyle(fontFamily: 'Lora', fontWeight: FontWeight.bold),
          headlineLarge: TextStyle(fontFamily: 'Lora', fontWeight: FontWeight.bold, fontSize: 32),
          headlineMedium: TextStyle(fontFamily: 'Lora', fontWeight: FontWeight.bold, fontSize: 24),
          titleLarge: TextStyle(fontFamily: 'Lora', fontWeight: FontWeight.bold, fontSize: 20),
          bodyLarge: TextStyle(fontFamily: 'Lora', fontSize: 18),
          bodyMedium: TextStyle(fontFamily: 'Lora', fontSize: 16),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B5E20),
          brightness: Brightness.dark,
        ),
        fontFamily: 'Lora',
      ),
      home: const GameScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
