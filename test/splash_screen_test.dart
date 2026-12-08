import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leftover_mobile/screens/splash_screen.dart';

void main() {
  Widget app() => MaterialApp(
    home: SplashScreen(
      duration: const Duration(milliseconds: 2800),
      waitForLogos: false,
      nextBuilder: (_) => const Scaffold(body: Text('Home')),
    ),
  );

  testWidgets('splash menampilkan logo dan kotak berkelap-kelip', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 1900));

    expect(find.bySemanticsLabel('LeftOver logo'), findsOneWidget);
    expect(find.bySemanticsLabel('LeftOver'), findsOneWidget);
    expect(find.byType(TwinklingTiles), findsOneWidget);
    expect(find.text('Home'), findsNothing);

    // Biarkan timer selesai supaya tes tidak meninggalkan timer aktif
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('setelah animasi pindah ke halaman berikutnya', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 2800));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Home'), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });
}
