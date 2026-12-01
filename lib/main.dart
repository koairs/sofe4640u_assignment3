import 'package:flutter/material.dart';

/// Brand colours used throughout the app (Red Lobster-inspired).
class AppColors {
  static const Color lobsterRed = Color(0xFFC8102E);
  static const Color deepNavy = Color(0xFF1B2A41);
  static const Color cream = Color(0xFFFFF8F0);
}

void main() {
  runApp(const RedLobsterApp());
}

/// Root widget: sets the app title and the app-wide theme.
class RedLobsterApp extends StatelessWidget {
  const RedLobsterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Red Lobster Orders',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.lobsterRed,
          primary: AppColors.lobsterRed,
          secondary: AppColors.deepNavy,
          surface: AppColors.cream,
        ),
        scaffoldBackgroundColor: AppColors.cream,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.lobsterRed,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.lobsterRed,
            foregroundColor: Colors.white,
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

/// Landing screen showing the app logo, name and tagline.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Red Lobster Orders')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(size: 120),
            const SizedBox(height: 16),
            Text(
              'Red Lobster Orders',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.lobsterRed,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text('Plan your seafood orders by day'),
          ],
        ),
      ),
    );
  }
}

/// Circular app logo built from a Material seafood icon.
class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({super.key, this.size = 80});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.lobsterRed,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.set_meal, color: Colors.white, size: size * 0.55),
    );
  }
}