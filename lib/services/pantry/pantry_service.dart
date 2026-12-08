import 'dart:convert';

import 'package:leftover_mobile/models/pantry_item.dart';
import 'package:leftover_mobile/services/api_client.dart';
import 'package:leftover_mobile/services/auth_storage.dart';

/// Error dari API pantry, pesannya sudah siap ditampilkan ke user.
class PantryException implements Exception {
  const PantryException(this.message, {this.isAuthError = false});

  final String message;

  /// true kalau belum login / token tidak berlaku lagi (Django membalas 401).
  final bool isAuthError;

  @override
  String toString() => message;
}

/// Akses ke /api/pantry/ dengan header `Authorization: Token <token>`.
///
/// Token diambil dari [AuthStorage] (disimpan saat login).
class PantryService {
  PantryService({ApiClient? client, Future<String?> Function()? readToken})
    : _client = client ?? ApiClient(),
      _readToken = readToken ?? AuthStorage.getToken;

  final ApiClient _client;
  final Future<String?> Function() _readToken;

  static const _basePath = '/api/pantry/';

  static const _sessionEnded = PantryException(
    'Your session has ended. Please log in again.',
    isAuthError: true,
  );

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

  /// true kalau ada token tersimpan (user sudah login di aplikasi).
  Future<bool> hasToken() async {
    final token = await _readToken();
    return token != null && token.isNotEmpty;
  }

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
    final response = await _send(
      (headers) => _client.get(
        _basePath,
        queryParameters: query.isEmpty ? null : query,
        headers: headers,
      ),
    );
    if (response is! List) throw _unexpected;

    return response
        .map((item) => PantryItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<PantrySummary> getSummary() async {
    final response = await _send(
      (headers) => _client.get('${_basePath}summary/', headers: headers),
    );
    if (response is Map<String, dynamic> &&
        response.containsKey('total_items')) {
      return PantrySummary.fromJson(response);
    }
    throw _unexpected;
  }

  Future<PantryItem> createItem(PantryItemInput input) async {
    final response = await _send(
      (headers) => _client.post(
        _basePath,
        headers: headers,
        body: jsonEncode(input.toJson()),
      ),
    );
    return _toItem(response);
  }

  Future<PantryItem> updateItem(int id, PantryItemInput input) async {
    final response = await _send(
      (headers) => _client.put(
        '$_basePath$id/',
        headers: headers,
        body: jsonEncode(input.toJson()),
      ),
    );
    return _toItem(response);
  }

  Future<void> deleteItem(int id) async {
    await _send(
      (headers) => _client.delete('$_basePath$id/', headers: headers),
    );
  }

  /// [itemIds] kosong -> semua bahan yang belum kedaluwarsa.
  Future<PantryRecipeKeywords> findRecipeKeywords(List<int> itemIds) async {
    final response = await _send(
      (headers) => _client.get(
        '${_basePath}find-recipes/',
        queryParameters: itemIds.isEmpty ? null : {'items': itemIds.join(',')},
        headers: headers,
      ),
    );
    if (response is Map<String, dynamic> && response.containsKey('keywords')) {
      return PantryRecipeKeywords.fromJson(response);
    }
    throw _unexpected;
  }

  List<String>? _ingredientNames;

  /// Saran nama bahan untuk kolom "Ingredient Name" (daftar bahan
  /// TheMealDB dari Django). Disimpan setelah berhasil diambil sekali.
  /// Saran hanya pelengkap: kalau gagal, kembalikan list kosong.
  Future<List<String>> getIngredientNames() async {
    final cached = _ingredientNames;
    if (cached != null) return cached;
    try {
      final response = await _send(
        (headers) =>
            _client.get('${_basePath}ingredient-names/', headers: headers),
      );
      final names = response is Map ? response['names'] : null;
      if (names is! List) return const [];
      return _ingredientNames = List<String>.unmodifiable(
        names.whereType<String>(),
      );
    } on PantryException {
      return const [];
    }
  }

  /// Pasang header token, lalu ubah error HTTP / jaringan jadi pesan
  /// yang bisa dibaca user.
  Future<dynamic> _send(
    Future<dynamic> Function(Map<String, String> headers) call,
  ) async {
    final token = await _readToken();
    if (token == null || token.isEmpty) throw _sessionEnded;

    try {
      return await call({'Authorization': 'Token $token'});
    } on ApiException catch (e) {
      throw _fromApiError(e);
    } on FormatException {
      // Django membalas HTML (mis. halaman error), bukan JSON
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
    throw _unexpected;
  }

  static const _unexpected = PantryException(
    'Unexpected response from server.',
  );

  /// 401 -> harus login lagi; 400 -> error validasi {"field": ["..."]};
  /// lainnya -> {"error"/"detail": "..."} kalau ada.
  PantryException _fromApiError(ApiException e) {
    if (e.statusCode == 0) {
      return const PantryException(
        'Cannot reach the server. Check your connection and try again.',
      );
    }

    if (e.statusCode == 408) {
      return const PantryException('Connection timed out. Please try again.');
    }

    if (e.statusCode == 401 || e.statusCode == 403) {
      return _sessionEnded;
    }

    dynamic body;
    try {
      body = jsonDecode(e.message);
    } on FormatException {
      body = null;
    }

    if (body is Map) {
      final error = body['error'] ?? body['detail'];
      if (error != null) return PantryException(error.toString());

      final messages = body.entries.map((entry) {
        final value = entry.value;
        final text = value is List ? value.join(' ') : value.toString();
        final label = _fieldLabels[entry.key] ?? entry.key;
        return '$label: $text';
      });
      if (messages.isNotEmpty) return PantryException(messages.join('\n'));
    }

    if (e.statusCode == 404) {
      return const PantryException(
        'This ingredient no longer exists. The list has been refreshed.',
      );
    }
    if (e.statusCode >= 500) {
      return const PantryException(
        'The server had a problem. Please try again later.',
      );
    }
    return _unexpected;
  }
}
