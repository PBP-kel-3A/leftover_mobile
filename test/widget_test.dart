import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leftover_mobile/screens/register_page.dart';

void main() {
  testWidgets('Halaman registrasi berhasil ditampilkan', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3));
    expect(find.text('Sign Up'), findsOneWidget);
  });

  testWidgets('Registrasi menolak form kosong', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));

    await tester.ensureVisible(find.text('Sign Up'));
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Username is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
    expect(find.text('Please confirm your password'), findsOneWidget);
  });
}
