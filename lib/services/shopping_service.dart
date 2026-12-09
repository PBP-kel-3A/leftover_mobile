import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:leftover_mobile/config.dart';
import 'package:leftover_mobile/models/shopping_item.dart';

/// Error dari API daftar belanja, berisi pesan yang siap ditampilkan.
class ShoppingApiException implements Exception {
  const ShoppingApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401 || statusCode == 403;

  @override
  String toString() => message;
}

/// Pemanggilan asinkron ke endpoint DRF modul Smart Shopping List.
///
/// Backend memakai TokenAuthentication: token didapat dari respons login
/// (`CookieRequest.jsonData['token']`) dan dikirim lewat header
/// `Authorization: Token <key>`.
class ShoppingService {
  ShoppingService({required this.token, http.Client? client})
    : _client = client ?? http.Client();

  final String token;
  final http.Client _client;

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json; charset=UTF-8',
    'Authorization': 'Token $token',
  };

  /// `GET /api/shopping/`
  Future<List<ShoppingItem>> fetchItems() async {
    final data = await _send(
      () => _client.get(Uri.parse(shoppingUrl), headers: _headers),
    );
    if (data is! List) {
      throw const ShoppingApiException('Invalid data format.');
    }
    return data
        .map((e) => ShoppingItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// `POST /api/shopping/`. Nama yang sudah ada (huruf besar/kecil bebas)
  /// menambah jumlah barang lama, lihat [ShoppingAddResult].
  Future<ShoppingAddResult> addItem({
    required String name,
    String quantity = '',
  }) async {
    final data = await _post(shoppingUrl, {'name': name, 'quantity': quantity});
    return ShoppingAddResult.fromJson(data as Map<String, dynamic>);
  }

  /// `POST /api/shopping/<id>/toggle/`
  Future<ShoppingItem> togglePurchased(int id) async {
    final data = await _post(shoppingToggleUrl(id));
    return ShoppingItem.fromJson(data as Map<String, dynamic>);
  }

  /// `POST /api/shopping/<id>/delete/`
  Future<void> deleteItem(int id) => _post(shoppingDeleteUrl(id));

  /// `POST /api/shopping/transfer/`
  ///
  /// Mengembalikan ID barang yang dipindahkan ke Pantry Tracker.
  Future<List<int>> transferPurchasedToPantry() async {
    final data = await _post(shoppingTransferUrl);
    final movedIds = (data as Map<String, dynamic>)['moved_ids'];
    if (movedIds is! List) {
      throw const ShoppingApiException('Invalid data format.');
    }
    return movedIds.cast<int>();
  }

  void close() => _client.close();

  Future<dynamic> _post(String url, [Map<String, dynamic>? body]) {
    return _send(
      () => _client.post(
        Uri.parse(url),
        headers: _headers,
        body: jsonEncode(body ?? const {}),
      ),
    );
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request();
    } catch (_) {
      throw const ShoppingApiException(
        'Unable to connect to the server. Check your internet connection.',
      );
    }

    dynamic data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      data = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    throw ShoppingApiException(
      _errorMessage(response.statusCode, data),
      statusCode: response.statusCode,
    );
  }

  /// Ambil pesan error dari respons DRF, misalnya `{"error": "..."}`,
  /// `{"detail": "..."}`, atau `{"name": ["..."]}`.
  String _errorMessage(int statusCode, dynamic data) {
    if (statusCode == 401 || statusCode == 403) {
      return 'Your session has expired. Please log in again.';
    }
    if (statusCode == 404) return 'Item not found.';
    if (data is Map) {
      final message = data['error'] ?? data['detail'];
      if (message is String && message.isNotEmpty) return message;
      for (final value in data.values) {
        if (value is List && value.isNotEmpty) return value.first.toString();
      }
    }
    return 'Something went wrong on the server ($statusCode).';
  }
}
