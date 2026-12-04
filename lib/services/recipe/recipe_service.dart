import 'dart:convert';

import 'package:leftover_mobile/models/recipe.dart';
import 'package:leftover_mobile/services/api_client.dart';

class RecipeService {
  RecipeService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Retrieves recipes with optional search and filtering.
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

    final decoded = await _apiClient.get(
      '/api/recipes/',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    ) as List<dynamic>;

    return decoded
        .map((item) => Recipe.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Creates a new recipe.
  Future<Recipe> createRecipe({
    required Recipe recipe,
    required String token,
  }) async {
    final recipeData = recipe.toJson()
      ..remove('id')
      ..remove('created_by')
      ..remove('date_modified');

    final decoded = await _apiClient.post(
      '/api/recipes/',
      headers: {'Authorization': 'Token $token'},
      body: jsonEncode(recipeData),
    ) as Map<String, dynamic>;

    return Recipe.fromJson(decoded);
  }

  /// Updates an existing recipe.
  Future<Recipe> updateRecipe({
    required int id,
    required Recipe recipe,
    required String token,
  }) async {
    final recipeData = recipe.toJson()
      ..remove('id')
      ..remove('created_by')
      ..remove('date_modified');

    final decoded = await _apiClient.put(
      '/api/recipes/$id/',
      headers: {'Authorization': 'Token $token'},
      body: jsonEncode(recipeData),
    ) as Map<String, dynamic>;

    return Recipe.fromJson(decoded);
  }

  /// Deletes an existing recipe.
  Future<void> deleteRecipe({required int id, required String token}) async {
    await _apiClient.delete(
      '/api/recipes/$id/',
      headers: {'Authorization': 'Token $token'},
    );
  }

  void close() {
    _apiClient.close();
  }
}
