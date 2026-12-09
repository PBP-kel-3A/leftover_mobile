import 'package:flutter/material.dart';
import 'package:leftover_mobile/screens/login_page.dart';

/// Keeps the caller's route and returns true only after successful login.
Future<bool> openLoginForResult(BuildContext context) async {
  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (routeContext) => LoginPage(
        onLoginSuccess: () => Navigator.of(routeContext).pop(true),
      ),
    ),
  );
  return result == true;
}
