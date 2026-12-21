// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/firebase_options.dart';
import 'package:my_project1/splashscreen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global notifiers — AccountScreen writes to these to toggle dark mode or
/// switch the active Vibe accent palette live across the app.
final ValueNotifier<ThemeMode> themeModeNotifier =
    ValueNotifier(ThemeMode.light);
final ValueNotifier<VibePalette> paletteNotifier =
    ValueNotifier(VibePalette.electric);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Web Firestore uses IndexedDB persistence by default; if it gets into a
    // bad state it throws INTERNAL ASSERTION FAILED. Disabling it on web
    // prevents this entirely with no functional downside.
    if (kIsWeb) {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false,
      );
    }
  } catch (e) {
    runApp(_FirebaseErrorApp(error: e.toString()));
    return;
  }

  // Restore saved theme mode & accent palette preference
  final prefs = await SharedPreferences.getInstance();
  final isDark = prefs.getBool('dark_mode') ?? false;
  themeModeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;

  final savedPalette = prefs.getString('vibe_palette');
  if (savedPalette != null) {
    paletteNotifier.value = VibePalette.values.firstWhere(
      (p) => p.name == savedPalette,
      orElse: () => VibePalette.electric,
    );
  }

  // Handle notification tap when app was terminated
  FirebaseMessaging.instance.getInitialMessage().then((message) {
    // Deep-link handling can be added here once named routes are set up
  });

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([themeModeNotifier, paletteNotifier]),
      builder: (_, __) {
        final palette = paletteNotifier.value;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Vibe',
          theme: AppTheme.lightFor(palette),
          darkTheme: AppTheme.darkFor(palette),
          themeMode: themeModeNotifier.value,
          themeAnimationDuration: const Duration(milliseconds: 350),
          themeAnimationCurve: Curves.easeOutCubic,
          home: const SplashScreen(),
        );
      },
    );
  }
}

class _FirebaseErrorApp extends StatelessWidget {
  final String error;
  const _FirebaseErrorApp({required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              'Failed to initialize Firebase:\n$error',
              style: const TextStyle(color: Colors.red, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
