import 'package:flutter/material.dart';

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leftover_mobile/models/pantry_item.dart';
import 'package:leftover_mobile/screens/pantry/pantry_form_sheet.dart';
import 'package:leftover_mobile/services/api_client.dart';
import 'package:leftover_mobile/services/pantry/pantry_service.dart';

/// Server palsu: mencatat request terakhir dan membalas sesuai [reply].
class FakeServer {
  http.Response Function(http.Request request)? reply;
  http.Request? last;

  late final client = MockClient((request) async {
    last = request;
    return reply!(request);
  });
}

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> itemJson({int id = 1}) => {
  'id': id,
  'name': 'Eggs',
  'category': 'protein',
  'quantity': '2.50',
  'unit': 'pcs',
  'storage': 'chiller',
  'expiry_date': '2026-12-06',
  'recipe_name': '',
  'quantity_display': '2.5',
  'unit_display': 'pcs',
  'days_left': 1,
  'status': 'soon',
  'status_tone': 'soon',
  'is_expired': false,
  'status_label': '1 day left',
};

void main() {
  group('validatePantryQuantity', () {
    final cases = <String, String?>{
      '': 'Quantity is required.',
      '   ': 'Quantity is required.',
      'abc': 'Enter a valid number.',
      '-1': 'Enter a valid number.',
      '1e3': 'Enter a valid number.',
      '1.': 'Enter a valid number.',
      '0': 'Must be greater than 0.',
      '0.00': 'Must be greater than 0.',
      '0.001': 'Max 2 decimal places.',
      '1.234': 'Max 2 decimal places.',
      '1000000': 'Max 999999.99.',
      '0.01': null,
      '2,5': null, // koma dianggap titik
      ' 12 ': null,
      '999999.99': null,
      '000012': null, // nol di depan tidak dihitung
    };
    cases.forEach((input, expected) {
      test('"$input" -> ${expected ?? 'valid'}', () {
        expect(validatePantryQuantity(input), expected);
      });
    });
  });

  group('PantryItem.fromJson', () {
    test('quantity string jadi angka', () {
      final item = PantryItem.fromJson(itemJson());
      expect(item.quantity, 2.5);
      expect(item.categoryLabel, 'Protein');
      expect(item.expiryDate, DateTime(2026, 12, 6));
    });

    test('kategori tidak dikenal tetap ditampilkan apa adanya', () {
      final item = PantryItem.fromJson({...itemJson(), 'category': 'zzz'});
      expect(item.categoryLabel, 'zzz');
    });
  });

  test('PantryItemInput mengirim tanggal dengan format Django', () {
    final input = PantryItemInput(
      name: 'Eggs',
      category: 'other',
      quantity: '2',
      unit: 'pcs',
      storage: 'chiller',
      expiryDate: DateTime(2026, 1, 5),
    );
    expect(input.toJson()['expiry_date'], '2026-01-05');
  });

  group('PantryService', () {
    late FakeServer server;
    late PantryService service;
    String? token;

    setUp(() {
      server = FakeServer();
      token = 'abc123';
      service = PantryService(
        client: ApiClient(client: server.client, baseUrl: 'http://test'),
        readToken: () async => token,
      );
    });

    test('daftar bahan + query pencarian + header token', () async {
      server.reply = (_) => jsonResponse([itemJson()]);
      final items = await service.getItems(
        search: ' egg ',
        category: 'protein',
        sort: 'name',
      );
      expect(items.single.name, 'Eggs');
      expect(server.last!.url.path, '/api/pantry/');
      expect(server.last!.url.queryParameters, {
        'search': 'egg',
        'category': 'protein',
        'sort': 'name',
      });
      expect(server.last!.headers['Authorization'], 'Token abc123');
    });

    test(
      'belum login (tidak ada token) -> isAuthError tanpa request',
      () async {
        token = null;
        expect(await service.hasToken(), isFalse);
        await expectLater(
          service.getItems(),
          throwsA(
            isA<PantryException>().having((e) => e.isAuthError, 'auth', true),
          ),
        );
        expect(server.last, isNull);
      },
    );

    test('token ditolak (401) -> isAuthError', () async {
      server.reply = (_) => jsonResponse({'detail': 'Invalid token.'}, 401);
      await expectLater(
        service.getItems(),
        throwsA(
          isA<PantryException>().having((e) => e.isAuthError, 'auth', true),
        ),
      );
    });

    test('error validasi memakai label field yang mudah dibaca', () async {
      server.reply = (_) => jsonResponse({
        'quantity': ['Ensure this value is greater than or equal to 0.01.'],
      }, 400);
      await expectLater(
        service.createItem(
          PantryItemInput(
            name: 'x',
            category: 'other',
            quantity: '0',
            unit: 'pcs',
            storage: 'chiller',
            expiryDate: DateTime(2026, 1, 1),
          ),
        ),
        throwsA(
          isA<PantryException>().having(
            (e) => e.message,
            'message',
            startsWith('Quantity: '),
          ),
        ),
      );
      expect(server.last!.method, 'POST');
    });

    test('balasan HTML (error 500) -> pesan server bermasalah', () async {
      server.reply = (_) => http.Response('<html>oops</html>', 500);
      await expectLater(
        service.getSummary(),
        throwsA(
          isA<PantryException>().having(
            (e) => e.message,
            'message',
            contains('server had a problem'),
          ),
        ),
      );
    });

    test('server mati -> pesan koneksi', () async {
      server.reply = (_) => throw http.ClientException('Failed to fetch');
      await expectLater(
        service.deleteItem(1),
        throwsA(
          isA<PantryException>().having(
            (e) => e.message,
            'message',
            contains('Cannot reach the server'),
          ),
        ),
      );
    });

    test('edit memakai PUT /api/pantry/<id>/', () async {
      server.reply = (_) => jsonResponse(itemJson(id: 7));
      await service.updateItem(
        7,
        PantryItemInput(
          name: 'Eggs',
          category: 'protein',
          quantity: '3',
          unit: 'pcs',
          storage: 'chiller',
          expiryDate: DateTime(2026, 12, 6),
        ),
      );
      expect(server.last!.method, 'PUT');
      expect(server.last!.url.path, '/api/pantry/7/');
      expect(jsonDecode(server.last!.body)['quantity'], '3');
    });

    test('hapus memakai DELETE /api/pantry/<id>/', () async {
      server.reply = (_) =>
          jsonResponse({'message': 'Pantry item deleted successfully.'});
      await service.deleteItem(7);
      expect(server.last!.method, 'DELETE');
      expect(server.last!.url.path, '/api/pantry/7/');
    });

    test('bahan sudah dihapus (404) -> pesan yang jelas', () async {
      server.reply = (_) => jsonResponse({'error': 'Item not found.'}, 404);
      await expectLater(
        service.deleteItem(7),
        throwsA(
          isA<PantryException>().having((e) => e.isAuthError, 'auth', false),
        ),
      );
    });

    test('cari resep mengirim id yang dicentang', () async {
      server.reply = (_) => jsonResponse({
        'keywords': ['eggs'],
        'skipped': ['Tulsi'],
        'catalog_empty': false,
      });
      final result = await service.findRecipeKeywords([3, 5]);
      expect(server.last!.url.path, '/api/pantry/find-recipes/');
      expect(server.last!.url.queryParameters['items'], '3,5');
      expect(result.keywords, ['eggs']);
      expect(result.skipped, ['Tulsi']);
    });
  });
  group('matchIngredientNames', () {
    const names = [
      'Chicken',
      'Egg',
      'Egg White',
      'Eggplant',
      'Free-range Eggs',
      'Parmigiano-reggiano',
    ];

    test('awalan dulu, lalu yang mengandung kata', () {
      expect(matchIngredientNames(names, 'egg'), [
        'Egg',
        'Egg White',
        'Eggplant',
        'Free-range Eggs',
        'Parmigiano-reggiano',
      ]);
    });

    test('kosong atau sudah persis satu-satunya -> tidak ada saran', () {
      expect(matchIngredientNames(names, '  '), isEmpty);
      expect(matchIngredientNames(names, 'chicken'), isEmpty);
      expect(matchIngredientNames(names, 'Egg White'), isEmpty);
    });

    test('dibatasi [limit]', () {
      expect(matchIngredientNames(names, 'e', limit: 2), hasLength(2));
    });
  });

  group('PantryService.getIngredientNames', () {
    test('diambil sekali lalu disimpan', () async {
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        expect(request.url.path, '/api/pantry/ingredient-names/');
        return jsonResponse({
          'names': ['Egg', 'Eggplant'],
        });
      });
      final service = PantryService(
        client: ApiClient(client: client, baseUrl: 'http://test'),
        readToken: () async => 'abc',
      );
      expect(await service.getIngredientNames(), ['Egg', 'Eggplant']);
      expect(await service.getIngredientNames(), ['Egg', 'Eggplant']);
      expect(calls, 1);
    });

    test('gagal -> list kosong, form tetap bisa dipakai', () async {
      final client = MockClient(
        (_) async => http.Response('<html>oops</html>', 500),
      );
      final service = PantryService(
        client: ApiClient(client: client, baseUrl: 'http://test'),
        readToken: () async => 'abc',
      );
      expect(await service.getIngredientNames(), isEmpty);
    });
  });

  testWidgets('kolom nama bahan menampilkan saran dan bisa dipilih', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showPantryFormSheet(
                context,
                ingredientNames: Future.value(['Egg', 'Egg White', 'Milk']),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'egg');
    await tester.pumpAndSettle();
    expect(find.text('Egg White', findRichText: true), findsOneWidget);
    expect(find.text('Milk', findRichText: true), findsNothing);

    await tester.tap(find.text('Egg White', findRichText: true));
    await tester.pumpAndSettle();
    final field = tester.widget<TextFormField>(
      find.byType(TextFormField).first,
    );
    expect(field.controller!.text, 'Egg White');
  });
}
