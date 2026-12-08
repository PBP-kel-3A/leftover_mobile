import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:leftover_mobile/config.dart';
import 'package:leftover_mobile/services/auth_storage.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  static const Duration _timeout = Duration(seconds: 30);

  Uri _uri(String path, {Map<String, String>? queryParameters}) {
    final cleanBase = baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final cleanPath = path.startsWith('/') ? path : '/$path';

    final uri = Uri.parse('$cleanBase$cleanPath');

    return queryParameters == null
        ? uri
        : uri.replace(queryParameters: queryParameters);
  }

  Future<Map<String, String>> _buildHeaders({
    Map<String, String>? headers,
    bool authenticated = false,
    bool hasBody = false,
  }) async {
    final result = <String, String>{
      'Accept': 'application/json',
      if (hasBody) 'Content-Type': 'application/json',
      ...?headers,
    };

    if (authenticated) {
      final token = await AuthStorage.getToken();

      if (token == null || token.trim().isEmpty) {
        throw const ApiException(401, 'Please log in first.');
      }

      result['Authorization'] = 'Token $token';
    }

    return result;
  }

  Object? _encodeBody(Object? body) {
    if (body == null || body is String) {
      return body;
    }

    return jsonEncode(body);
  }

  Future<dynamic> _execute(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(_timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw const ApiException(408, 'Connection timed out. Please try again');
    } on http.ClientException {
      throw const ApiException(0, 'Unable to connect to the server.');
    }
  }

  Future<dynamic> get(
    String path, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = false,
  }) async {
    final requestHeaders = await _buildHeaders(
      headers: headers,
      authenticated: authenticated,
    );

    return _execute(
      () => _client.get(
        _uri(path, queryParameters: queryParameters),
        headers: requestHeaders,
      ),
    );
  }

  Future<dynamic> post(
    String path, {
    Map<String, String>? headers,
    Object? body,
    bool authenticated = false,
  }) async {
    final requestHeaders = await _buildHeaders(
      headers: headers,
      authenticated: authenticated,
      hasBody: true,
    );

    return _execute(
      () => _client.post(
        _uri(path),
        headers: requestHeaders,
        body: _encodeBody(body),
      ),
    );
  }

  Future<dynamic> put(
    String path, {
    Map<String, String>? headers,
    Object? body,
    bool authenticated = false,
  }) async {
    final requestHeaders = await _buildHeaders(
      headers: headers,
      authenticated: authenticated,
      hasBody: true,
    );

    return _execute(
      () => _client.put(
        _uri(path),
        headers: requestHeaders,
        body: _encodeBody(body),
      ),
    );
  }

  Future<dynamic> patch(
    String path, {
    Map<String, String>? headers,
    Object? body,
    bool authenticated = false,
  }) async {
    final requestHeaders = await _buildHeaders(
      headers: headers,
      authenticated: authenticated,
      hasBody: true,
    );

    return _execute(
      () => _client.patch(
        _uri(path),
        headers: requestHeaders,
        body: _encodeBody(body),
      ),
    );
  }

  Future<dynamic> delete(
    String path, {
    Map<String, String>? headers,
    bool authenticated = false,
  }) async {
    final requestHeaders = await _buildHeaders(
      headers: headers,
      authenticated: authenticated,
    );

    return _execute(() => _client.delete(_uri(path), headers: requestHeaders));
  }

  Future<dynamic> multipart(
    String method,
    String path, {
    required Map<String, String> fields,
    required List<http.MultipartFile> files,
    bool authenticated = false,
  }) async {
    final requestHeaders = await _buildHeaders(authenticated: authenticated);

    final request = http.MultipartRequest(method.toUpperCase(), _uri(path));

    request.headers.addAll(requestHeaders);
    request.fields.addAll(fields);
    request.files.addAll(files);

    return _execute(() async {
      final streamedResponse = await _client.send(request);
      return http.Response.fromStream(streamedResponse);
    });
  }

  dynamic _processResponse(http.Response response) {
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        response.statusCode,
        body.isEmpty ? 'Request failed.' : body,
      );
    }

    if (body.trim().isEmpty) {
      return null;
    }

    try {
      return jsonDecode(body);
    } on FormatException {
      throw ApiException(
        response.statusCode,
        'Invalid server response format.',
      );
    }
  }

  void close() {
    _client.close();
  }
}
