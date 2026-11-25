import 'package:flutter/cupertino.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_shell.dart';
import 'auth_screen.dart';
import 'auth_service.dart';
import 'firebase_options.dart';
import 'theme_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Restores the logged-in user after a refresh / app restart.
  await AuthService.restoreSession();
  runApp(const TaskMindApp());
}

ThemeData _buildTheme(bool dark) {
  final bg = dark ? const Color(0xFF17343B) : const Color(0xFFE3F0E9);
  final surface = dark ? const Color(0xFF203F43) : const Color(0xFFF5FBF7);
  final text = dark ? const Color(0xFFE2F5EB) : const Color(0xFF17343B);
  final brand = dark ? const Color(0xFFA9D8C5) : const Color(0xFF326253);
  final border = dark ? const Color(0xFF527D70) : const Color(0xFFA9CBBE);

  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF326253),
    brightness: dark ? Brightness.dark : Brightness.light,
  ).copyWith(primary: brand, surface: surface, onSurface: text);

  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final fontFamily = GoogleFonts.plusJakartaSans().fontFamily;

  return base.copyWith(
    scaffoldBackgroundColor: bg,
    canvasColor: bg,

    cardColor: dark
        ? const Color(0xFF294B49)
        : const Color(0xFFF5FBF7),

    cardTheme: CardThemeData(
      color: dark
          ? const Color(0xFF294B49)
          : const Color(0xFFF5FBF7),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: border),
      ),
    ),

    dividerColor: border,

    dividerTheme: DividerThemeData(
      color: border,
      thickness: 1,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: dark
          ? const Color(0xFF294B49)
          : const Color(0xFFF5FBF7),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: surface,
      foregroundColor: text,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        color: text,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: brand,
        foregroundColor: dark ? Colors.black : Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: brand, width: 2),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
    }),
  );
}

class TaskMindApp extends StatelessWidget {
  const TaskMindApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeService.darkMode,
      builder: (context, isDark, _) {
        return MaterialApp(
          title: 'TaskMind',
          debugShowCheckedModeBanner: false,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: _buildTheme(false),
          darkTheme: _buildTheme(true),
          home: AuthService.currentUser != null
              ? const AppShell()
              : const AuthScreen(),
        );
      },
    );
  }
}