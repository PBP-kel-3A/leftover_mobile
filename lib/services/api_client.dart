import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:leftover_mobile/config.dart';
import 'package:leftover_mobile/models/recipe.dart';

/// Exception thrown when an API request returns a non-2xx status code.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// HTTP client for the LeftOver Django REST Framework backend.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  /// Builds a URI from the API base URL and endpoint path.
  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  /// Retrieves recipes with optional search and filtering parameters.
  Future<List<Recipe>> getRecipes({
    String? search,
    String? category,
    List<String>? ingredients,
  }) async {
    final queryParameters = <String, String>{};

    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }

    if (category != null && category.trim().isNotEmpty) {
      queryParameters['category'] = category.trim();
    }

    if (ingredients != null && ingredients.isNotEmpty) {
      final ingredientNames = ingredients
          .map((ingredient) => ingredient.trim())
          .where((ingredient) => ingredient.isNotEmpty)
          .toList();

      if (ingredientNames.isNotEmpty) {
        queryParameters['ingredients'] = ingredientNames.join(',');
      }
    }

    final uri = _uri('/api/recipes/').replace(
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );

    final response = await _client.get(
      uri,
      headers: const {'Accept': 'application/json'},
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as List<dynamic>;

    return decoded
        .map((item) => Recipe.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Checks whether the HTTP response indicates success.
  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    throw ApiException(response.statusCode, response.body);
  }

  /// Closes the underlying HTTP client.
  void close() {
    _client.close();
  }
}
