import 'package:flutter_test/flutter_test.dart';
import 'package:leftover_mobile/models/shopping_item.dart';

void main() {
  group('ShoppingItem.fromJson', () {
    test('membaca semua field dari API', () {
      final item = ShoppingItem.fromJson({
        'id': 7,
        'name': 'Kecap',
        'quantity': '1 botol',
        'is_purchased': true,
        'created_at': '2026-12-07T10:00:00Z',
        'updated_at': '2026-12-07T11:00:00Z',
      });

      expect(item.id, 7);
      expect(item.name, 'Kecap');
      expect(item.quantity, '1 botol');
      expect(item.isPurchased, isTrue);
      expect(item.createdAt, DateTime.utc(2026, 12, 7, 10));
      expect(item.updatedAt, DateTime.utc(2026, 12, 7, 11));
    });

    test('field kosong memakai nilai default', () {
      final item = ShoppingItem.fromJson({'id': 1, 'name': 'Tahu'});

      expect(item.quantity, '');
      expect(item.isPurchased, isFalse);
      expect(item.createdAt, isNull);
    });
  });

  test('copyWith hanya mengubah status beli', () {
    const item = ShoppingItem(id: 1, name: 'Tahu', quantity: '2 pcs');
    final bought = item.copyWith(isPurchased: true);

    expect(bought.isPurchased, isTrue);
    expect(bought.id, 1);
    expect(bought.name, 'Tahu');
    expect(bought.quantity, '2 pcs');
  });

  test('ShoppingAddResult membaca flag merged', () {
    final result = ShoppingAddResult.fromJson({
      'merged': true,
      'item': {'id': 3, 'name': 'tahu', 'quantity': '3 pcs'},
    });

    expect(result.merged, isTrue);
    expect(result.item.id, 3);
    expect(result.item.quantity, '3 pcs');
  });
}
