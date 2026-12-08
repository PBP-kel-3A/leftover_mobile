import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leftover_mobile/screens/shopping_list_page.dart';
import 'package:leftover_mobile/services/shopping_service.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'fake_shopping_backend.dart';

void main() {
  late FakeShoppingBackend backend;

  setUp(() => backend = FakeShoppingBackend());

  Future<void> pumpPage(WidgetTester tester, {bool loggedIn = true}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final request = CookieRequest();
    if (loggedIn) {
      request.loggedIn = true;
      request.jsonData = {'token': backend.token};
    }

    await tester.pumpWidget(
      Provider<CookieRequest>.value(
        value: request,
        child: MaterialApp(
          home: ShoppingListPage(
            serviceFactory: (token) =>
                ShoppingService(token: token, client: backend.client),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Text nameText(WidgetTester tester, String name) {
    return tester.widget<Text>(
      find.byWidgetPredicate(
        (w) => w is Text && (w.textSpan?.toPlainText().contains(name) ?? false),
      ),
    );
  }

  testWidgets('harus login dulu sebelum memakai daftar belanja', (
    tester,
  ) async {
    await pumpPage(tester, loggedIn: false);

    expect(
      find.text('Login dulu untuk memakai Smart Shopping List.'),
      findsOne,
    );
    expect(find.byKey(const Key('shopping-name-field')), findsNothing);
    expect(backend.requests, isEmpty);
  });

  testWidgets('menampilkan barang dan jumlah di setiap tab', (tester) async {
    backend.addItem('Kecap', quantity: '1 botol');
    backend.addItem('Tempe');
    backend.addItem('Gula', purchased: true);

    await pumpPage(tester);

    expect(find.text('Semua (3)'), findsOne);
    expect(find.text('Belum Dibeli (2)'), findsOne);
    expect(find.text('Sudah Dibeli (1)'), findsOne);

    await tester.tap(find.text('Sudah Dibeli (1)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Gula', findRichText: true), findsOne);
    expect(find.textContaining('Kecap', findRichText: true), findsNothing);

    await tester.tap(find.text('Belum Dibeli (2)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Gula', findRichText: true), findsNothing);
    expect(find.textContaining('Kecap', findRichText: true), findsOne);
  });

  testWidgets('centang langsung mencoret barang sebelum server membalas', (
    tester,
  ) async {
    backend.addItem('Kecap', quantity: '1 botol');
    await pumpPage(tester);

    backend.holdToggle = Completer<void>();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    // Server belum membalas, tapi barang sudah dicoret.
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    expect(
      nameText(tester, 'Kecap').style?.decoration,
      TextDecoration.lineThrough,
    );
    expect(find.text('Sudah Dibeli (1)'), findsOne);

    backend.holdToggle!.complete();
    await tester.pumpAndSettle();
    expect(backend.items.single['is_purchased'], isTrue);
  });

  testWidgets('centang dibatalkan kalau server gagal', (tester) async {
    backend.addItem('Kecap');
    await pumpPage(tester);

    backend.failToggle = true;
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    expect(find.textContaining('Gagal memperbarui status'), findsOne);
  });

  testWidgets('tahu / Tahu / TAHU menambah jumlah, bukan barang baru', (
    tester,
  ) async {
    await pumpPage(tester);

    Future<void> add(String name, String quantity) async {
      await tester.enterText(
        find.byKey(const Key('shopping-name-field')),
        name,
      );
      await tester.enterText(
        find.byKey(const Key('shopping-quantity-field')),
        quantity,
      );
      await tester.tap(find.byKey(const Key('shopping-add-button')));
      await tester.pumpAndSettle();
    }

    await add('tahu', '1 pcs');
    await add('Tahu', '2 pcs');
    await add('TAHU', '1 pcs');

    expect(find.byType(Checkbox), findsOne);
    expect(find.text('Semua (1)'), findsOne);
    expect(find.textContaining('(4 pcs)', findRichText: true), findsOne);
    expect(find.text('Jumlah tahu ditambah jadi 4 pcs.'), findsOne);
    // Form dikosongkan setelah berhasil.
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const Key('shopping-name-field')),
              matching: find.byType(TextField),
            ),
          )
          .controller
          ?.text,
      isEmpty,
    );
  });

  testWidgets('nama bahan wajib diisi', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(const Key('shopping-add-button')));
    await tester.pumpAndSettle();

    expect(find.text('Nama bahan wajib diisi'), findsOne);
    expect(backend.requests.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('hapus barang', (tester) async {
    backend.addItem('Kecap');
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Hapus Kecap'));
    await tester.pumpAndSettle();

    expect(find.byType(Checkbox), findsNothing);
    expect(backend.items, isEmpty);
  });

  testWidgets('pindahkan barang tercoret ke stok dapur', (tester) async {
    backend.addItem('Telur', quantity: '10 butir', purchased: true);
    backend.addItem('Gula');
    await pumpPage(tester);

    await tester.tap(find.text('Pindahkan tercoret ke stok dapur (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pindahkan'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Telur', findRichText: true), findsNothing);
    expect(find.textContaining('Gula', findRichText: true), findsOne);
    expect(find.text('Semua (1)'), findsOne);
    expect(backend.items.map((i) => i['name']), ['Gula']);
  });

  testWidgets('tombol pindahkan nonaktif kalau belum ada yang dicoret', (
    tester,
  ) async {
    backend.addItem('Gula');
    await pumpPage(tester);

    final button = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('Pindahkan tercoret ke stok dapur'),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
    expect(button.onPressed, isNull);
  });
}
