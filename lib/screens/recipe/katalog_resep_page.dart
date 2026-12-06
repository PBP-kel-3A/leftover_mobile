import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
  static const Color _darkGreen = Color(0xFF244A39);
  static const Color _darkRed = Color(0xFF811D10);
  static const Color _cream = Color(0xFFF7F5EF);
  static const List<Map<String, String>> _quickIngredients = [
    {'label': '🥚  Egg', 'value': 'Egg'},
    {'label': '🍗  Chicken', 'value': 'Chicken'},
    {'label': '🧅  Onion', 'value': 'Onion'},
    {'label': '🥔  Potato', 'value': 'Potato'},
  ];

  String? _token;
  bool _isLoggedIn = false;
  bool _isLoadingAuth = true;
  final FavoriteService _favoriteService = FavoriteService();
  final Map<int, int> _favoriteIdsByRecipe = {};
  final Set<int> _busyRecipeIds = {};
  bool _isLoadingFavoriteStatus = false;

  @override
  void initState() {
    super.initState();
    _recipesFuture = _loadInitialRecipes();
    _loadAuthData();
  }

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
      // Keep the catalog usable if favorite status cannot be fetched.
    } finally {
      if (mounted) setState(() => _isLoadingFavoriteStatus = false);
    }
  }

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

      setState(() => _categories = categories);
    }

    return recipes;
  }

  Future<void> _applyFilters() async {
    final future = _recipeService.getRecipes(
      search: _searchController.text.trim(),
      category: _selectedCategory,
      ingredients: List<String>.from(_selectedIngredients),
    );

    setState(() => _recipesFuture = future);

    try {
      await future;
    } catch (_) {
      // FutureBuilder displays the request error.
    }
  }

  Future<void> _clearFilters() async {
    _searchController.clear();
    _ingredientController.clear();

    setState(() {
      _selectedCategory = null;
      _selectedIngredients.clear();
    });

    await _applyFilters();
  }

  Future<void> _reloadRecipes() => _applyFilters();

  void _toggleQuickIngredient(String value) {
    setState(() {
      final existingIndex = _selectedIngredients.indexWhere(
        (item) => item.toLowerCase() == value.toLowerCase(),
      );

      if (existingIndex >= 0) {
        _selectedIngredients.removeAt(existingIndex);
      } else {
        _selectedIngredients.add(value);
      }
    });

    _applyFilters();
  }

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

    _applyFilters();
  }

  Future<void> _openFilterSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                20 + MediaQuery.of(context).viewInsets.bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.black12,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Filter Recipes',
                      style: GoogleFonts.montserrat(
                        textStyle: const TextStyle(
                          color: _darkGreen,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Narrow down recipes by category.',
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Category',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      isExpanded: true,
                      decoration: InputDecoration(
                        hintText: 'All categories',
                        filled: true,
                        fillColor: _cream,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: _categories
                          .map(
                            (category) => DropdownMenuItem<String>(
                              value: category,
                              child: Text(category),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() => _selectedCategory = value);
                        setSheetState(() {});
                      },
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              Navigator.pop(sheetContext);
                              await _clearFilters();
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _darkRed,
                              side: const BorderSide(color: _darkRed),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            child: const Text('Reset all'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              _applyFilters();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _darkRed,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            child: const Text('Apply Filter'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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

  Widget _buildFavoriteButton(Recipe recipe) {
    final recipeId = recipe.id;
    final favoriteId = recipeId == null ? null : _favoriteIdsByRecipe[recipeId];
    final isBusy = recipeId != null && _busyRecipeIds.contains(recipeId);

    return IconButton(
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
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
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              favoriteId == null ? Icons.favorite_border : Icons.favorite,
              size: 19,
            ),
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
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildSearchSection(),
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
                if (recipes.isEmpty) return _buildEmptyState();

                return RefreshIndicator(
                  onRefresh: _reloadRecipes,
                  child: GridView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.73,
                        ),
                    itemCount: recipes.length,
                    itemBuilder: (context, index) {
                      return _buildRecipeCard(recipes[index]);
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

  Widget _buildSearchSection() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF1F0E7), Color(0xFF6F9D87)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(42)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 20,
        20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "What's on the menu today?",
                      style: GoogleFonts.montserrat(
                        textStyle: TextStyle(
                          color: Color(0xFF64251D),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      "Let's raid the pantry!",
                      style: TextStyle(color: Color(0xFF64251D), fontSize: 17),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Image.asset(
                'assets/images/Header-recipe.png',
                width: 64,
                height: 64,
                fit: BoxFit.contain,
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _applyFilters(),
                    decoration: InputDecoration(
                      hintText: 'Search by name or category...',
                      hintStyle: const TextStyle(
                        color: Colors.black45,
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Colors.black45,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: _darkRed,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: _openFilterSheet,
                  borderRadius: BorderRadius.circular(16),
                  child: const SizedBox(
                    width: 52,
                    height: 48,
                    child: Icon(Icons.tune, color: Colors.white, size: 27),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _darkRed,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Filter by Your Leftovers:',
                  style: GoogleFonts.montserrat(
                    textStyle: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 7,
                  runSpacing: 8,
                  children: _quickIngredients.map((ingredient) {
                    final value = ingredient['value']!;
                    final selected = _selectedIngredients.any(
                      (item) => item.toLowerCase() == value.toLowerCase(),
                    );

                    return InkWell(
                      onTap: () => _toggleQuickIngredient(value),
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFFF3DCD3)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: selected
                              ? Border.all(color: const Color(0xFFFFB79F))
                              : null,
                        ),
                        child: Text(
                          ingredient['label']!,
                          style: const TextStyle(
                            color: Color(0xFF54251F),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 44,
                  child: TextField(
                    controller: _ingredientController,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addIngredient(),
                    decoration: InputDecoration(
                      hintText: 'Or type an ingredient then press Enter...',
                      hintStyle: const TextStyle(
                        color: Colors.black45,
                        fontSize: 12,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Colors.black45,
                        size: 21,
                      ),
                      suffixIcon: IconButton(
                        tooltip: 'Add ingredient',
                        onPressed: _addIngredient,
                        icon: const Icon(Icons.add, color: _darkRed),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                if (_selectedIngredients.any(
                  (item) => !_quickIngredients.any(
                    (quick) =>
                        quick['value']!.toLowerCase() == item.toLowerCase(),
                  ),
                )) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: _selectedIngredients
                        .where(
                          (item) => !_quickIngredients.any(
                            (quick) =>
                                quick['value']!.toLowerCase() ==
                                item.toLowerCase(),
                          ),
                        )
                        .map(
                          (ingredient) => Chip(
                            label: Text(
                              ingredient,
                              style: const TextStyle(fontSize: 11),
                            ),
                            deleteIcon: const Icon(Icons.close, size: 15),
                            onDeleted: () {
                              setState(
                                () => _selectedIngredients.remove(ingredient),
                              );
                              _applyFilters();
                            },
                            visualDensity: VisualDensity.compact,
                            backgroundColor: Colors.white,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeCard(Recipe recipe) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      color: const Color(0xFFECEEEA),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      child: InkWell(
        onTap: () => _openRecipeDetail(recipe),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty
                      ? Image.network(
                          recipe.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return _buildImagePlaceholder();
                          },
                        )
                      : _buildImagePlaceholder(),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: _buildFavoriteButton(recipe),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Text(
                      recipe.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.montserrat(
                        textStyle: const TextStyle(
                          color: Color(0xFF202522),
                          fontSize: 13,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    if (recipe.category != null &&
                        recipe.category!.trim().isNotEmpty)
                      Text(
                        'Category: ${recipe.category}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 11,
                        ),
                      ),
                    const SizedBox(height: 5),
                    Text(
                      '${recipe.ingredients.length} ingredients',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _primaryGreen,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: const Color(0xFFE0E5DF),
      alignment: Alignment.center,
      child: const Icon(Icons.restaurant_menu, color: _primaryGreen, size: 38),
    );
  }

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
