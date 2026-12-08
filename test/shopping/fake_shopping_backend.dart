import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Backend palsu untuk `/api/shopping/` yang meniru aturan server:
/// nama yang sama (huruf besar/kecil bebas) menambah jumlah barang lama.
class FakeShoppingBackend {
  FakeShoppingBackend({this.token = 'test-token'});

  final String token;
  final List<Map<String, dynamic>> items = [];
  final List<http.Request> requests = [];
  int _nextId = 1;

  /// Kalau diisi, respons toggle ditahan sampai completer ini selesai.
  Completer<void>? holdToggle;

  /// Kalau `true`, toggle dibalas error 500.
  bool failToggle = false;

  Map<String, dynamic> addItem(
    String name, {
    String quantity = '',
    bool purchased = false,
  }) {
    final item = {
      'id': _nextId++,
      'name': name,
      'quantity': quantity,
      'is_purchased': purchased,
      'created_at': '2026-12-07T10:00:00Z',
      'updated_at': '2026-12-07T10:00:00Z',
    };
    items.add(item);
    return item;
  }

  MockClient get client => MockClient(_handle);

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    if (request.headers['Authorization'] != 'Token $token') {
      return _json({'detail': 'Invalid token.'}, 401);
    }

    final path = request.url.path;
    if (path == '/api/shopping/' && request.method == 'GET') {
      return _json(items);
    }
    if (path == '/api/shopping/' && request.method == 'POST') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final name = (body['name'] as String).trim();
      final quantity = (body['quantity'] as String? ?? '').trim();
      if (name.isEmpty) return _json({'error': 'Nama bahan wajib diisi.'}, 400);

      final existing = items.where(
        (i) =>
            i['is_purchased'] == false &&
            (i['name'] as String).toLowerCase() == name.toLowerCase(),
      );
      if (existing.isNotEmpty) {
        final item = existing.first;
        item['quantity'] = _sum(item['quantity'] as String, quantity);
        return _json({'merged': true, 'item': item});
      }
      return _json({
        'merged': false,
        'item': addItem(name, quantity: quantity),
      }, 201);
    }
    if (path == '/api/shopping/transfer/') {
      final moved = [
        for (final i in items)
          if (i['is_purchased'] == true) i['id'],
      ];
      if (moved.isEmpty) {
        return _json({'error': 'Belum ada barang yang dicoret.'}, 400);
      }
      items.removeWhere((i) => moved.contains(i['id']));
      return _json({'moved_ids': moved, 'count': moved.length});
    }

    final match = RegExp(r'^/api/shopping/(\d+)/(toggle|delete)/$')
        .firstMatch(path);
    if (match != null) {
      final id = int.parse(match.group(1)!);
      final item = items.where((i) => i['id'] == id).firstOrNull;
      if (item == null) return _json({'detail': 'Not found.'}, 404);

      if (match.group(2) == 'delete') {
        items.remove(item);
        return _json({'id': id});
      }
      if (holdToggle != null) await holdToggle!.future;
      if (failToggle) return _json({'error': 'Server error'}, 500);
      item['is_purchased'] = !(item['is_purchased'] as bool);
      return _json(item);
    }
    return _json({'detail': 'Not found.'}, 404);
  }

  /// Penjumlahan sederhana untuk tes: "1 pcs" + "2 pcs" -> "3 pcs".
  static String _sum(String a, String b) {
    int amount(String s) => int.tryParse(s.split(' ').first) ?? 1;
    final unit = a.contains(' ') ? a.substring(a.indexOf(' ')) : '';
    return '${amount(a) + amount(b)}$unit';
  }

  static http.Response _json(Object body, [int status = 200]) {
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );
  }
}
