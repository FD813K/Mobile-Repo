// main.dart - the app starts here and opens the Login screen
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'data.dart';
import 'firebase_options.dart';
import 'screens/auth_gate.dart';

TextTheme _editorialTextTheme() {
  final base = ThemeData.light().textTheme.apply(
    bodyColor: textDark,
    displayColor: textDark,
    fontFamily: GoogleFonts.spaceGrotesk().fontFamily,
    fontFamilyFallback: const ['Archivo'],
  );

  TextStyle? regular(TextStyle? style) =>
      style?.copyWith(fontWeight: FontWeight.w400);

  return base.copyWith(
    displayLarge: regular(base.displayLarge),
    displayMedium: regular(base.displayMedium),
    displaySmall: regular(base.displaySmall),
    headlineLarge: regular(base.headlineLarge),
    headlineMedium: regular(base.headlineMedium),
    headlineSmall: regular(base.headlineSmall),
    titleLarge: regular(base.titleLarge),
    titleMedium: regular(base.titleMedium),
    titleSmall: regular(base.titleSmall),
    bodyLarge: regular(base.bodyLarge),
    bodyMedium: regular(base.bodyMedium),
    bodySmall: regular(base.bodySmall),
    labelLarge: regular(base.labelLarge),
    labelMedium: regular(base.labelMedium),
    labelSmall: regular(base.labelSmall),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? firebaseError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on FirebaseException catch (error, stackTrace) {
    debugPrint('Firebase initialization failed: $error\n$stackTrace');
    firebaseError = error.message ?? error.code;
  } on UnsupportedError catch (error) {
    firebaseError = error.message;
  }
  runApp(LogbookApp(firebaseError: firebaseError));
}

// ============================================================
// THE APP (StatelessWidget - it never changes, so no state needed)
// ============================================================
class LogbookApp extends StatelessWidget {
  final String? firebaseError;

  const LogbookApp({super.key, this.firebaseError});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LOGBOOK',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: const ColorScheme.light(
          primary: primary,
          onPrimary: background,
          secondary: accentRed,
          onSecondary: background,
          error: accentRed,
          onError: background,
          surface: background,
          onSurface: textDark,
        ),
        scaffoldBackgroundColor: background,
        fontFamily: GoogleFonts.spaceGrotesk().fontFamily,
        fontFamilyFallback: const ['Archivo'],
        textTheme: _editorialTextTheme(),
        appBarTheme: AppBarTheme(
          backgroundColor: surface,
          foregroundColor: textDark,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          toolbarHeight: 60,
          titleTextStyle: TextStyle(
            color: textDark,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            fontFamily: GoogleFonts.spaceGrotesk().fontFamily,
            fontFamilyFallback: ['Archivo'],
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ButtonStyle(
            animationDuration: const Duration(milliseconds: 180),
            backgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.pressed)
                  ? const Color(0xFFA9473B)
                  : accentRed,
            ),
            foregroundColor: WidgetStateProperty.all(surface),
            overlayColor:
                WidgetStateProperty.all(surface.withValues(alpha: 0.12)),
            shadowColor:
                WidgetStateProperty.all(accentRed.withValues(alpha: 0.28)),
            elevation: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.pressed)
                  ? 1
                  : states.contains(WidgetState.hovered)
                      ? 5
                      : 3,
            ),
            minimumSize: WidgetStateProperty.all(const Size(64, 46)),
            padding: WidgetStateProperty.all(
              const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
            shape: WidgetStateProperty.all(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            textStyle: WidgetStateProperty.all(
              const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: ButtonStyle(
            animationDuration: const Duration(milliseconds: 180),
            foregroundColor: WidgetStateProperty.all(primary),
            backgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.pressed)
                  ? const Color(0xFFE7F4F0)
                  : surface,
            ),
            overlayColor:
                WidgetStateProperty.all(primary.withValues(alpha: 0.08)),
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.hovered) ||
                        states.contains(WidgetState.pressed)
                    ? primary
                    : const Color(0xFFDDE8E3),
                width: 1.2,
              ),
            ),
            minimumSize: WidgetStateProperty.all(const Size(64, 46)),
            shape: WidgetStateProperty.all(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            textStyle: WidgetStateProperty.all(
              const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: false,
          labelStyle: const TextStyle(
            color: textGrey,
            fontSize: 11,
            letterSpacing: 0.5,
          ),
          border: const UnderlineInputBorder(
            borderSide: BorderSide(color: textDark, width: 2),
          ),
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: textDark, width: 2),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: textDark, width: 3),
          ),
          errorBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: accentRed, width: 2),
          ),
          focusedErrorBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: accentRed, width: 3),
          ),
        ),
        checkboxTheme: CheckboxThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          side: const BorderSide(color: textGrey, width: 1.5),
          fillColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? primary : surface,
          ),
          checkColor: WidgetStateProperty.all(surface),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: textDark,
          contentTextStyle: TextStyle(color: surface),
          behavior: SnackBarBehavior.fixed,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          elevation: 0,
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE8EEEB),
          thickness: 1,
          space: 1,
        ),
        cardTheme: const CardThemeData(
          color: surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(18)),
            side: BorderSide(color: Color(0xFFDDE8E3), width: 1),
          ),
        ),
      ),
      home: firebaseError == null
          ? const AuthGate()
          : FirebaseSetupErrorPage(message: firebaseError!),
    );
  }
}
