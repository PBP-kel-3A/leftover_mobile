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

  @override
  Widget build(BuildContext context) {
    return Provider<CookieRequest>(
      create: (_) => CookieRequest(),
      child: MaterialApp(
        title: 'LeftOver',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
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
