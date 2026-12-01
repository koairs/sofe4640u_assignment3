import 'package:material_ui/material_ui.dart';

/// Brand colours used throughout the app (Red Lobster-inspired).
class AppColors {
  static const Color lobsterRed = Color(0xFFC8102E);
  static const Color deepNavy = Color(0xFF1B2A41);
  static const Color cream = Color(0xFFFFF8F0);
}

/// Builds the app-wide Material theme from the brand colours.
ThemeData buildAppTheme() {
  return ThemeData(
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
  );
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