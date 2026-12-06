import 'dart:convert';

import 'package:leftover_mobile/models/favorite.dart';
import 'package:leftover_mobile/services/api_client.dart';

/// Handles authenticated requests for a user's favorite recipes.
class FavoriteService {
  FavoriteService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;
  static const _basePath = '/api/favorites/';

  Map<String, String> _authHeaders(String token) => {
    'Authorization': 'Token $token',
  };

  /// Retrieves the signed-in user's favorites, optionally filtered by search
  /// text or recipe category.
  Future<List<Favorite>> getFavorites({
    required String token,
    String? search,
    String? category,
  }) async {
    final queryParameters = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }
    if (category != null && category.trim().isNotEmpty) {
      queryParameters['category'] = category.trim();
    }

    final decoded = await _apiClient.get(
      _basePath,
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
      headers: _authHeaders(token),
    ) as List<dynamic>;

    return decoded
        .map((item) => Favorite.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Retrieves one favorite by its favorite ID.
  Future<Favorite> getFavorite({
    required int favoriteId,
    required String token,
  }) async {
    final decoded = await _apiClient.get(
      '$_basePath$favoriteId/',
      headers: _authHeaders(token),
    ) as Map<String, dynamic>;

    return Favorite.fromJson(decoded);
  }

  /// Adds a recipe to the signed-in user's favorites.
  ///
  /// If that recipe is already a favorite, the API returns the existing item.
  Future<Favorite> addFavorite({
    required int recipeId,
    required String token,
    String personalNote = '',
  }) async {
    final decoded = await _apiClient.post(
      _basePath,
      headers: _authHeaders(token),
      body: jsonEncode({'recipe_id': recipeId, 'personal_note': personalNote}),
    ) as Map<String, dynamic>;

    return Favorite.fromJson(decoded);
  }

  /// Updates the personal note on a favorite.
  Future<Favorite> updateFavoriteNote({
    required int favoriteId,
    required String personalNote,
    required String token,
  }) async {
    final decoded = await _apiClient.patch(
      '$_basePath$favoriteId/',
      headers: _authHeaders(token),
      body: jsonEncode({'personal_note': personalNote}),
    ) as Map<String, dynamic>;

    return Favorite.fromJson(decoded);
  }

  /// Removes a favorite using its favorite ID (not the recipe ID).
  Future<void> deleteFavorite({
    required int favoriteId,
    required String token,
  }) async {
    await _apiClient.delete(
      '$_basePath$favoriteId/',
      headers: _authHeaders(token),
    );
  }

  void close() {
    _apiClient.close();
  }
}
