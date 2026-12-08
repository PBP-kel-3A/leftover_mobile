import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:leftover_mobile/screens/splash_screen.dart';

void main() {
  runApp(const LeftOverApp());
}

class LeftOverApp extends StatelessWidget {
  const LeftOverApp({super.key});

  // Plus Jakarta Sans untuk body, subtitle, label, dan tombol.
  // Montserrat untuk display, headline, dan title.
  static TextTheme get _leftoverTextTheme {
    final jakartaSans = ThemeData.light().textTheme.apply(
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
    );

    return jakartaSans.copyWith(
      displayLarge: GoogleFonts.montserrat(textStyle: jakartaSans.displayLarge),
      displayMedium: GoogleFonts.montserrat(
        textStyle: jakartaSans.displayMedium,
      ),
      displaySmall: GoogleFonts.montserrat(textStyle: jakartaSans.displaySmall),
      headlineLarge: GoogleFonts.montserrat(
        textStyle: jakartaSans.headlineLarge,
      ),
      headlineMedium: GoogleFonts.montserrat(
        textStyle: jakartaSans.headlineMedium,
      ),
      headlineSmall: GoogleFonts.montserrat(
        textStyle: jakartaSans.headlineSmall,
      ),
      titleLarge: GoogleFonts.montserrat(textStyle: jakartaSans.titleLarge),
      titleMedium: GoogleFonts.montserrat(textStyle: jakartaSans.titleMedium),
      titleSmall: GoogleFonts.montserrat(textStyle: jakartaSans.titleSmall),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Provider<CookieRequest>(
      create: (_) => CookieRequest(),
      child: MaterialApp(
        title: 'LeftOver',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          textTheme: _leftoverTextTheme,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF315D47),
            primary: const Color(0xFF315D47),
          ),
          scaffoldBackgroundColor: const Color(0xFFFAF9F6),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF315D47),
            foregroundColor: Colors.white,
            centerTitle: true,
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
