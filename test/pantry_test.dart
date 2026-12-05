import 'package:flutter_test/flutter_test.dart';
import 'package:leftover_mobile/models/pantry_item.dart';
import 'package:leftover_mobile/screens/pantry/pantry_form_sheet.dart';
import 'package:leftover_mobile/services/pantry/pantry_service.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

/// CookieRequest palsu: membalas apa pun yang diatur di [reply].
class FakeRequest extends CookieRequest {
  dynamic Function(String url)? reply;
  String? lastUrl;
  String? lastBody;

  @override
  Future<dynamic> get(String url) async {
    lastUrl = url;
    return reply!(url);
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    lastUrl = url;
    lastBody = data as String;
    return reply!(url);
  }
}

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
    late FakeRequest request;
    late PantryService service;

    setUp(() {
      request = FakeRequest();
      service = PantryService(request);
    });

    test('daftar bahan + query pencarian', () async {
      request.reply = (_) => [itemJson()];
      final items = await service.getItems(
        search: ' egg ',
        category: 'protein',
        sort: 'name',
      );
      expect(items.single.name, 'Eggs');
      final uri = Uri.parse(request.lastUrl!);
      expect(uri.queryParameters, {
        'search': 'egg',
        'category': 'protein',
        'sort': 'name',
      });
    });

    test('sesi habis -> isAuthError', () async {
      request.reply = (_) => {'error': 'Authentication required.'};
      await expectLater(
        service.getItems(),
        throwsA(
          isA<PantryException>().having((e) => e.isAuthError, 'auth', true),
        ),
      );
    });

    test('error validasi memakai label field yang mudah dibaca', () async {
      request.reply = (_) => {
        'quantity': ['Ensure this value is greater than or equal to 0.01.'],
      };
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
    });

    test('balasan HTML (error 500) -> pesan server bermasalah', () async {
      request.reply = (_) => throw const FormatException('<html>');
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
      request.reply = (_) => throw Exception('Failed to fetch');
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

    test('hapus memakai endpoint POST /delete/', () async {
      request.reply = (_) => {'message': 'Pantry item deleted successfully.'};
      await service.deleteItem(7);
      expect(request.lastUrl, endsWith('/api/pantry/7/delete/'));
    });

    test('cari resep mengirim id yang dicentang', () async {
      request.reply = (_) => {
        'keywords': ['eggs'],
        'skipped': ['Tulsi'],
        'catalog_empty': false,
      };
      final result = await service.findRecipeKeywords([3, 5]);
      expect(request.lastUrl, endsWith('find-recipes/?items=3,5'));
      expect(result.keywords, ['eggs']);
      expect(result.skipped, ['Tulsi']);
    });
  });
}
