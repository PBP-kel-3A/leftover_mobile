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
  final ScrollController _scrollController = ScrollController();

  bool _showScrollToTop = false;
  bool _showCompactSearch = false;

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
    _scrollController.addListener(_handleScroll);
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;

    final shouldShowTop = _scrollController.offset > 300;
    final shouldShowCompact = _scrollController.offset > 240;

    if ((shouldShowTop != _showScrollToTop ||
            shouldShowCompact != _showCompactSearch) &&
        mounted) {
      setState(() {
        _showScrollToTop = shouldShowTop;
        _showCompactSearch = shouldShowCompact;
      });
    }
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;

    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeInOutCubic,
    );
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

  Future<void> _openIngredientsSheet() async {
    final draftIngredients = List<String>.from(_selectedIngredients);
    final customIngredientController = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            bool isSelected(String value) => draftIngredients.any(
              (item) => item.toLowerCase() == value.toLowerCase(),
            );

            void toggleIngredient(String value) {
              setSheetState(() {
                if (isSelected(value)) {
                  draftIngredients.removeWhere(
                    (item) => item.toLowerCase() == value.toLowerCase(),
                  );
                } else {
                  draftIngredients.add(value);
                }
              });
            }

            void addCustomIngredient() {
              final value = customIngredientController.text.trim();
              if (value.isEmpty || isSelected(value)) return;

              setSheetState(() {
                draftIngredients.add(value);
                customIngredientController.clear();
              });
            }

            return SafeArea(
              top: false,
              child: Container(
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
                child: SingleChildScrollView(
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
                        'Select Your Ingredients',
                        style: GoogleFonts.montserrat(
                          textStyle: const TextStyle(
                            color: _darkGreen,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Choose ingredients you have at home.',
                        style: TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _quickIngredients.map((ingredient) {
                          final value = ingredient['value']!;
                          final selected = isSelected(value);

                          return FilterChip(
                            selected: selected,
                            label: Text(ingredient['label']!),
                            selectedColor: const Color(0xFFE3EFE5),
                            checkmarkColor: _primaryGreen,
                            side: BorderSide(
                              color: selected ? _primaryGreen : Colors.black12,
                            ),
                            onSelected: (_) => toggleIngredient(value),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: customIngredientController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => addCustomIngredient(),
                        decoration: InputDecoration(
                          hintText: 'Add another ingredient...',
                          prefixIcon: const Icon(Icons.add),
                          suffixIcon: IconButton(
                            onPressed: addCustomIngredient,
                            icon: const Icon(Icons.add_circle),
                            color: _darkRed,
                          ),
                          filled: true,
                          fillColor: _cream,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      if (draftIngredients.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Selected ingredients',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: draftIngredients.map((ingredient) {
                            return InputChip(
                              label: Text(ingredient),
                              onDeleted: () => toggleIngredient(ingredient),
                              deleteIconColor: _darkRed,
                              backgroundColor: const Color(0xFFE3EFE5),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setSheetState(draftIngredients.clear);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _darkRed,
                                side: const BorderSide(color: _darkRed),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                              ),
                              child: const Text('Clear'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _selectedIngredients
                                    ..clear()
                                    ..addAll(draftIngredients);
                                });
                                Navigator.pop(sheetContext);
                                _applyFilters();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _darkRed,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                              ),
                              child: Text('Apply (${draftIngredients.length})'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    customIngredientController.dispose();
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
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _recipeService.close();
    _favoriteService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FutureBuilder<List<Recipe>>(
        future: _recipesFuture,
        builder: (context, snapshot) {
          final List<Widget> slivers = [
            // Full header: title, expanded search, and ingredient filters.
            // It scrolls away with the recipe catalog.
            SliverToBoxAdapter(child: _buildSearchSection()),

            // Compact search controls: this row pins to the top after the
            // expanded header has scrolled out of view.
            SliverPersistentHeader(
              pinned: true,
              delegate: _CompactSearchHeaderDelegate(
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  offset: _showCompactSearch
                      ? Offset.zero
                      : const Offset(0, -0.08),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    opacity: _showCompactSearch ? 1 : 0,
                    child: IgnorePointer(
                      ignoring: !_showCompactSearch,
                      child: _buildCompactSearchBar(),
                    ),
                  ),
                ),
              ),
            ),
          ];

          if (snapshot.connectionState == ConnectionState.waiting) {
            slivers.add(
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              ),
            );
          } else if (snapshot.hasError) {
            slivers.add(
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildErrorState(snapshot.error),
              ),
            );
          } else {
            final recipes = snapshot.data ?? const <Recipe>[];

            if (recipes.isEmpty) {
              slivers.add(
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.restaurant_menu,
                            size: 56,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No recipes found.',
                            style: TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            } else {
              slivers.add(
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.73,
                        ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildRecipeCard(recipes[index]),
                      childCount: recipes.length,
                    ),
                  ),
                ),
              );
            }
          }

          return RefreshIndicator(
            onRefresh: _reloadRecipes,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: slivers,
            ),
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AnimatedSlide(
            duration: const Duration(milliseconds: 220),
            offset: _showScrollToTop ? Offset.zero : const Offset(0, 0.5),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              opacity: _showScrollToTop ? 1 : 0,
              child: IgnorePointer(
                ignoring: !_showScrollToTop,
                child: FloatingActionButton.small(
                  heroTag: 'scrollToTopButton',
                  onPressed: _scrollToTop,
                  backgroundColor: _darkRed,
                  foregroundColor: Colors.white,
                  tooltip: 'Back to top',
                  child: const Icon(Icons.arrow_upward),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'addRecipeButton',
            onPressed: _isLoadingAuth ? null : _openCreateRecipePage,
            backgroundColor: _primaryGreen,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Add Recipe'),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactSearchBar() {
    return Material(
      color: const Color(0xFFF1F0E7),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _applyFilters(),
                      decoration: InputDecoration(
                        hintText: 'Search recipes...',
                        hintStyle: const TextStyle(
                          color: Colors.black45,
                          fontSize: 13,
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Colors.black45,
                          size: 21,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                _compactActionButton(
                  icon: Icons.tune,
                  tooltip: 'Filter by category',
                  onTap: _openFilterSheet,
                ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                InkWell(
                  onTap: _openIngredientsSheet,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _primaryGreen,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.add, color: Colors.white, size: 15),
                        SizedBox(width: 3),
                        Text(
                          'Ingredients',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_selectedIngredients.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 32,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _selectedIngredients.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 5),
                        itemBuilder: (context, index) {
                          final ingredient = _selectedIngredients[index];
                          return InputChip(
                            label: Text(
                              ingredient,
                              style: const TextStyle(fontSize: 10),
                            ),
                            onDeleted: () {
                              setState(
                                () => _selectedIngredients.remove(ingredient),
                              );
                              _applyFilters();
                            },
                            deleteIconColor: _darkRed,
                            backgroundColor: const Color(0xFFE3EFE5),
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            padding: EdgeInsets.zero,
                          );
                        },
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Choose what you have at home',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.black54, fontSize: 11),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _compactActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _darkRed,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: SizedBox(
          width: 46,
          height: 42,
          child: Tooltip(
            message: tooltip,
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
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
}

class _CompactSearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  _CompactSearchHeaderDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 104;

  @override
  double get maxExtent => 104;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    // The sliver reserves exactly 104px. Force the child to occupy that
    // full extent so paintExtent and layoutExtent stay consistent.
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(covariant _CompactSearchHeaderDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}
