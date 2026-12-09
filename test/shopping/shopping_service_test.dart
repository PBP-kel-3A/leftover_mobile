import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leftover_mobile/services/shopping_service.dart';

import 'fake_shopping_backend.dart';

void main() {
  late FakeShoppingBackend backend;
  late ShoppingService service;

  setUp(() {
    backend = FakeShoppingBackend();
    service = ShoppingService(token: backend.token, client: backend.client);
  });

  test('mengirim header token pada setiap request', () async {
    await service.fetchItems();

    expect(
      backend.requests.single.headers['Authorization'],
      'Token test-token',
    );
  });

  test('fetchItems mengubah JSON menjadi ShoppingItem', () async {
    backend.addItem('Tempe', quantity: '2 papan');
    backend.addItem('Gula', purchased: true);

    final items = await service.fetchItems();

    expect(items.map((i) => i.name), ['Tempe', 'Gula']);
    expect(items.last.isPurchased, isTrue);
  });

  test('tahu, Tahu, dan TAHU dianggap barang yang sama', () async {
    final first = await service.addItem(name: 'tahu', quantity: '1 pcs');
    final second = await service.addItem(name: 'Tahu', quantity: '2 pcs');
    final third = await service.addItem(name: 'TAHU', quantity: '1 pcs');

    expect(first.merged, isFalse);
    expect(second.merged, isTrue);
    expect(third.merged, isTrue);
    expect(third.item.id, first.item.id);
    expect(third.item.quantity, '4 pcs');
    expect(backend.items, hasLength(1));
  });

  test('togglePurchased, deleteItem, dan transfer', () async {
    final item = backend.addItem('Telur', quantity: '10 butir');

    final toggled = await service.togglePurchased(item['id'] as int);
    expect(toggled.isPurchased, isTrue);

    expect(await service.transferPurchasedToPantry(), [item['id']]);
    expect(backend.items, isEmpty);

    final other = backend.addItem('Gula');
    await service.deleteItem(other['id'] as int);
    expect(backend.items, isEmpty);
  });

  test('pesan error dari server diteruskan', () async {
    expect(
      () => service.addItem(name: '  '),
      throwsA(
        isA<ShoppingApiException>().having(
          (e) => e.message,
          'message',
          'Nama bahan wajib diisi.',
        ),
      ),
    );
  });

  test('token tidak berlaku ditandai unauthorized', () async {
    final expired = ShoppingService(token: 'salah', client: backend.client);

    expect(
      expired.fetchItems,
      throwsA(
        isA<ShoppingApiException>().having(
          (e) => e.isUnauthorized,
          'isUnauthorized',
          isTrue,
        ),
      ),
    );
  });

  test('membaca error validasi DRF berbentuk list', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'name': ['Pastikan field ini tidak lebih dari 100 karakter.'],
        }),
        400,
      ),
    );
    final svc = ShoppingService(token: 't', client: client);

    expect(
      () => svc.addItem(name: 'x'),
      throwsA(
        isA<ShoppingApiException>().having(
          (e) => e.message,
          'message',
          'Pastikan field ini tidak lebih dari 100 karakter.',
        ),
      ),
    );
  });

  test('gagal koneksi menghasilkan pesan yang ramah', () async {
    final client = MockClient((_) async => throw Exception('offline'));
    final svc = ShoppingService(token: 't', client: client);

    expect(
      svc.fetchItems,
      throwsA(
        isA<ShoppingApiException>().having(
          (e) => e.message,
          'message',
          contains('Unable to connect'),
        ),
      ),
    );
  });
}
