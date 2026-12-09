import 'package:flutter/material.dart';
import 'package:leftover_mobile/theme/app_design.dart';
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
        theme: AppTheme.light,
        home: const SplashScreen(),
      ),
    );
  }
}
