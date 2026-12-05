import 'package:flutter/material.dart';
import 'package:leftover_mobile/models/recipe.dart';
import 'package:leftover_mobile/services/recipe/recipe_service.dart';
import 'package:leftover_mobile/screens/recipe/recipe_detail_page.dart';
import 'package:leftover_mobile/screens/recipe/create_recipe_page.dart';
import 'package:leftover_mobile/services/auth_storage.dart';
import 'package:leftover_mobile/services/favorite_service.dart';

class KatalogResepPage extends StatefulWidget {
  const KatalogResepPage({super.key});

  @override
  State<KatalogResepPage> createState() => _KatalogResepPageState();
}

class _KatalogResepPageState extends State<KatalogResepPage> {
  final RecipeService _recipeService = RecipeService();

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _ingredientController = TextEditingController();

  late Future<List<Recipe>> _recipesFuture;

  List<String> _categories = [];
  final List<String> _selectedIngredients = [];

  String? _selectedCategory;

  static const Color _primaryGreen = Color(0xFF315D47);
  static const Color _darkRed = Color(0xFF811D10);

  String? _token;
  bool _isLoggedIn = false;
  bool _isLoadingAuth = true;
  final FavoriteService _favoriteService = FavoriteService();
  final Map<int, int> _favoriteIdsByRecipe = {};
  final Set<int> _busyRecipeIds = {};
  bool _isLoadingFavoriteStatus = false;

  Future<void> _loadAuthData() async {
    final token = await AuthStorage.getToken();

    if (!mounted) return;

    setState(() {
      _token = token;
      _isLoggedIn = token != null && token.isNotEmpty;
      _isLoadingAuth = false;
    });
    if (token != null && token.isNotEmpty) {
      await _loadFavoriteStatus(token);
    }
  }

  Future<void> _loadFavoriteStatus(String token) async {
    if (!mounted) return;
    setState(() => _isLoadingFavoriteStatus = true);
    try {
      final favorites = await _favoriteService.getFavorites(token: token);
      final favoriteIds = <int, int>{};
      for (final favorite in favorites) {
        final recipeId = favorite.recipe.id;
        if (recipeId != null) favoriteIds[recipeId] = favorite.id;
      }
      if (!mounted) return;
      setState(() {
        _favoriteIdsByRecipe
          ..clear()
          ..addAll(favoriteIds);
      });
    } catch (_) {
      // POST is idempotent, so the button remains safe if this lookup fails.
    } finally {
      if (mounted) setState(() => _isLoadingFavoriteStatus = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _recipesFuture = _loadInitialRecipes();
    _loadAuthData();
  }

  /// Loads the initial recipes and extracts available categories.
  Future<List<Recipe>> _loadInitialRecipes() async {
    final recipes = await _recipeService.getRecipes();

    if (mounted) {
      final categories =
          recipes
              .map((recipe) => recipe.category)
              .whereType<String>()
              .where((category) => category.trim().isNotEmpty)
              .toSet()
              .toList()
            ..sort();

      setState(() {
        _categories = categories;
      });
    }

    return recipes;
  }

  /// Adds an ingredient to the selected ingredient list.
  void _addIngredient() {
    final ingredient = _ingredientController.text.trim();

    if (ingredient.isEmpty) return;

    final alreadyExists = _selectedIngredients.any(
      (item) => item.toLowerCase() == ingredient.toLowerCase(),
    );

    if (alreadyExists) {
      _ingredientController.clear();
      return;
    }

    setState(() {
      _selectedIngredients.add(ingredient);
      _ingredientController.clear();
    });
  }

  /// Requests recipes using the selected search filters.
  Future<void> _applyFilters() async {
    final future = _recipeService.getRecipes(
      search: _searchController.text,
      category: _selectedCategory,
      ingredients: _selectedIngredients,
    );

    setState(() {
      _recipesFuture = future;
    });

    try {
      await future;
    } catch (_) {
      // The error is displayed by FutureBuilder.
    }
  }

  /// Clears all filters and retrieves all recipes.
  Future<void> _clearFilters() async {
    _searchController.clear();
    _ingredientController.clear();

    setState(() {
      _selectedCategory = null;
      _selectedIngredients.clear();
    });

    await _applyFilters();
  }

  /// Reloads recipes while preserving the current filters.
  Future<void> _reloadRecipes() async {
    await _applyFilters();
  }

  Future<void> _openCreateRecipePage() async {
    if (!_isLoggedIn || _token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to create a recipe.')),
      );
      return;
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => CreateRecipePage(token: _token)),
    );

    if (result == true && mounted) {
      await _reloadRecipes();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _ingredientController.dispose();
    _recipeService.close();
    _favoriteService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Search and filter section
          _buildSearchSection(),

          // Recipe results
          Expanded(
            child: FutureBuilder<List<Recipe>>(
              future: _recipesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _buildErrorState(snapshot.error);
                }

                final recipes = snapshot.data ?? const <Recipe>[];

                if (recipes.isEmpty) {
                  return _buildEmptyState();
                }

                return RefreshIndicator(
                  onRefresh: _reloadRecipes,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: recipes.length,
                    itemBuilder: (context, index) {
                      final recipe = recipes[index];
                      return _buildRecipeCard(recipe);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoadingAuth ? null : _openCreateRecipePage,
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Recipe'),
      ),
    );
  }

  /// Builds the search and filter panel.

  Widget _buildSearchSection() {
    return Container(
      width: double.infinity,
      color: _darkRed,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search label
          const Text(
            'Search for recipes',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),

          // Compact search field
          SizedBox(
            height: 44,
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _applyFilters(),
              decoration: InputDecoration(
                hintText: 'Search by name, category, or origin...',
                hintStyle: const TextStyle(fontSize: 13),
                prefixIcon: const Icon(Icons.search, size: 20),
                prefixIconConstraints: const BoxConstraints(minWidth: 40),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Expandable filters
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              iconColor: Colors.white,
              collapsedIconColor: Colors.white,
              textColor: Colors.white,
              collapsedTextColor: Colors.white,
              visualDensity: VisualDensity.compact,
              title: const Text(
                'Category & Ingredients',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              children: [
                // Category filter
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Category',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  isExpanded: true,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  hint: const Text(
                    'All categories',
                    style: TextStyle(fontSize: 13),
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('All categories'),
                    ),
                    ..._categories.map(
                      (category) => DropdownMenuItem<String>(
                        value: category,
                        child: Text(
                          category,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedCategory = value;
                    });
                  },
                ),

                const SizedBox(height: 12),

                // Ingredient filter
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Available cooking ingredients',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                SizedBox(
                  height: 44,
                  child: TextField(
                    controller: _ingredientController,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addIngredient(),
                    decoration: InputDecoration(
                      hintText: 'Type an ingredient and press Enter...',
                      hintStyle: const TextStyle(fontSize: 12),
                      prefixIcon: const Icon(Icons.restaurant, size: 20),
                      prefixIconConstraints: const BoxConstraints(minWidth: 40),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                // Selected ingredient chips
                if (_selectedIngredients.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      children: _selectedIngredients.map((ingredient) {
                        return Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            ingredient,
                            style: const TextStyle(fontSize: 12),
                          ),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted: () {
                            setState(() {
                              _selectedIngredients.remove(ingredient);
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Search and reset buttons
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: ElevatedButton.icon(
                    onPressed: _applyFilters,
                    icon: const Icon(Icons.search, size: 18),
                    label: const Text('Search'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 40,
                child: OutlinedButton(
                  onPressed: _clearFilters,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: const Text('Reset'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Builds an individual recipe card.
  Widget _buildRecipeCard(Recipe recipe) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty)
            Image.network(
              recipe.imageUrl!,
              width: double.infinity,
              height: 180,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const SizedBox(
                  height: 180,
                  child: Center(
                    child: Icon(Icons.broken_image_outlined, size: 48),
                  ),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _openRecipeDetail(recipe),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            recipe.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    _buildFavoriteButton(recipe),
                  ],
                ),
                const SizedBox(height: 4),
                if (recipe.category != null)
                  Text('Category: ${recipe.category}'),
                if (recipe.area != null) Text('Origin: ${recipe.area}'),
                const SizedBox(height: 8),
                Text(
                  '${recipe.ingredients.length} ingredients',
                  style: const TextStyle(
                    color: _primaryGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoriteButton(Recipe recipe) {
    final recipeId = recipe.id;
    final favoriteId = recipeId == null ? null : _favoriteIdsByRecipe[recipeId];
    final isBusy = recipeId != null && _busyRecipeIds.contains(recipeId);

    return IconButton(
      tooltip: favoriteId == null
          ? 'Add to favorites'
          : 'Remove from favorites',
      onPressed:
          recipeId == null ||
              isBusy ||
              _isLoadingAuth ||
              _isLoadingFavoriteStatus
          ? null
          : () => _toggleFavorite(recipe),
      color: favoriteId == null ? Colors.grey : const Color(0xFFA92415),
      icon: isBusy || _isLoadingFavoriteStatus
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(favoriteId == null ? Icons.favorite_border : Icons.favorite),
    );
  }

  Future<void> _toggleFavorite(Recipe recipe) async {
    final recipeId = recipe.id;
    final token = _token;
    if (recipeId == null) return;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to save favorites.')),
      );
      return;
    }
    if (_busyRecipeIds.contains(recipeId)) return;

    setState(() => _busyRecipeIds.add(recipeId));
    try {
      final favoriteId = _favoriteIdsByRecipe[recipeId];
      if (favoriteId != null) {
        await _favoriteService.deleteFavorite(
          favoriteId: favoriteId,
          token: token,
        );
        if (!mounted) return;
        setState(() => _favoriteIdsByRecipe.remove(recipeId));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recipe removed from favorites.')),
        );
      } else {
        final favorite = await _favoriteService.addFavorite(
          recipeId: recipeId,
          token: token,
        );
        if (!mounted) return;
        setState(() => _favoriteIdsByRecipe[recipeId] = favorite.id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recipe added to favorites.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update favorite: $error')),
      );
    } finally {
      if (mounted) setState(() => _busyRecipeIds.remove(recipeId));
    }
  }

  Future<void> _openRecipeDetail(Recipe recipe) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => RecipeDetailPage(recipe: recipe)),
    );

    if (!mounted) return;
    if (result == true) await _reloadRecipes();
    if (_token != null && _token!.isNotEmpty) {
      await _loadFavoriteStatus(_token!);
    }
  }

  /// Displays an error when the API request fails.
  Widget _buildErrorState(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            const Text(
              'Failed to load recipes.',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('$error', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _reloadRecipes,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  /// Displays a message when no recipes match the filters.
  Widget _buildEmptyState() {
    return RefreshIndicator(
      onRefresh: _reloadRecipes,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 140),
          Icon(Icons.restaurant_menu, size: 56, color: Colors.grey),
          SizedBox(height: 16),
          Center(
            child: Text('No recipes found.', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
