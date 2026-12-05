import 'dart:convert';

import 'package:leftover_mobile/config.dart';
import 'package:leftover_mobile/models/pantry_item.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

/// Error dari API pantry, pesannya sudah siap ditampilkan ke user.
class PantryException implements Exception {
  const PantryException(this.message, {this.isAuthError = false});

  final String message;

  /// true kalau sesi login habis / belum login (Django membalas 401).
  final bool isAuthError;

  @override
  String toString() => message;
}

/// Akses ke /api/pantry/ memakai sesi login dari CookieRequest.
///
/// CookieRequest hanya punya GET dan POST, jadi edit dan hapus memakai
/// endpoint POST /edit/ dan /delete/ di Django.
class PantryService {
  PantryService(this._request);

  final CookieRequest _request;

  // Nama field di Django -> label yang dilihat user
  static const _fieldLabels = {
    'name': 'Ingredient name',
    'category': 'Category',
    'quantity': 'Quantity',
    'unit': 'Unit',
    'storage': 'Storage location',
    'expiry_date': 'Expiry date',
    'recipe_name': 'Recipe catalog name',
  };

  Future<List<PantryItem>> getItems({
    String? search,
    String? category,
    String? sort,
  }) async {
    final query = <String, String>{
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (category != null && category.isNotEmpty) 'category': category,
      if (sort != null && sort.isNotEmpty) 'sort': sort,
    };
    final url = Uri.parse(pantryUrl)
        .replace(queryParameters: query.isEmpty ? null : query);

    final response = await _send(() => _request.get(url.toString()));
    if (response is! List) throw _toException(response);

    return response
        .map((item) => PantryItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<PantrySummary> getSummary() async {
    final response = await _send(() => _request.get('${pantryUrl}summary/'));
    if (response is Map<String, dynamic> &&
        response.containsKey('total_items')) {
      return PantrySummary.fromJson(response);
    }
    throw _toException(response);
  }

  Future<PantryItem> createItem(PantryItemInput input) async {
    final response = await _send(
      () => _request.postJson(pantryUrl, jsonEncode(input.toJson())),
    );
    return _toItem(response);
  }

  Future<PantryItem> updateItem(int id, PantryItemInput input) async {
    final response = await _send(
      () =>
          _request.postJson('$pantryUrl$id/edit/', jsonEncode(input.toJson())),
    );
    return _toItem(response);
  }

  Future<void> deleteItem(int id) async {
    final response = await _send(
      () => _request.postJson('$pantryUrl$id/delete/', '{}'),
    );
    if (response is Map && response.containsKey('message')) return;
    throw _toException(response);
  }

  /// [itemIds] kosong -> semua bahan yang belum kedaluwarsa.
  Future<PantryRecipeKeywords> findRecipeKeywords(List<int> itemIds) async {
    final query = itemIds.isEmpty ? '' : '?items=${itemIds.join(',')}';
    final response = await _send(
      () => _request.get('${pantryUrl}find-recipes/$query'),
    );
    if (response is Map<String, dynamic> && response.containsKey('keywords')) {
      return PantryRecipeKeywords.fromJson(response);
    }
    throw _toException(response);
  }

  /// Ubah error jaringan / respons bukan JSON jadi pesan yang bisa dibaca.
  Future<dynamic> _send(Future<dynamic> Function() call) async {
    try {
      return await call();
    } on FormatException {
      // Django membalas HTML (mis. halaman error 500), bukan JSON
      throw const PantryException(
        'The server had a problem. Please try again later.',
      );
    } on PantryException {
      rethrow;
    } catch (_) {
      throw const PantryException(
        'Cannot reach the server. Check your connection and try again.',
      );
    }
  }

  PantryItem _toItem(dynamic response) {
    if (response is Map<String, dynamic> && response.containsKey('id')) {
      return PantryItem.fromJson(response);
    }
    throw _toException(response);
  }

  /// {"error": "..."} atau error validasi serializer {"field": ["..."]}.
  PantryException _toException(dynamic response) {
    if (response is Map) {
      final error = response['error'] ?? response['detail'];
      if (error != null) {
        final text = error.toString();
        final isAuth =
            text == 'Authentication required.' ||
            text.contains('credentials were not provided');
        return PantryException(
          isAuth ? 'Your session has ended. Please log in again.' : text,
          isAuthError: isAuth,
        );
      }
      final messages = response.entries.map((entry) {
        final value = entry.value;
        final text = value is List ? value.join(' ') : value.toString();
        final label = _fieldLabels[entry.key] ?? entry.key;
        return '$label: $text';
      });
      if (messages.isNotEmpty) return PantryException(messages.join('\n'));
    }
    return const PantryException('Unexpected response from server.');
  }
}
