import 'package:flutter/material.dart';
import 'package:leftover_mobile/models/favorite.dart';
import 'package:leftover_mobile/screens/recipe/recipe_detail_page.dart';
import 'package:leftover_mobile/screens/login_page.dart';
import 'package:leftover_mobile/services/api_client.dart';
import 'package:leftover_mobile/services/auth_storage.dart';
import 'package:leftover_mobile/services/favorite_service.dart';
import 'package:leftover_mobile/services/recipe/recipe_service.dart';
import 'package:leftover_mobile/theme/app_design.dart';
import 'package:leftover_mobile/widgets/top_snack_bar.dart';

class FavoritPage extends StatefulWidget {
  const FavoritPage({super.key});

  @override
  State<FavoritPage> createState() => _FavoritPageState();
}

class _FavoritPageState extends State<FavoritPage> {
  static const _darkGreen = AppColors.forest;
  static const _green = AppColors.leaf;
  static const _darkRed = Color(0xFF8A1C11);
  static const _titleColor = Color(0xFF5D0F08);
  static const _muted = AppColors.muted;
  static const _noteBackground = AppColors.cream;

  final FavoriteService _favoriteService = FavoriteService();
  final RecipeService _recipeService = RecipeService();
  final TextEditingController _searchController = TextEditingController();
  final Set<int> _busyFavoriteIds = {};

  List<Favorite> _favorites = [];
  Map<int, int> _ingredientCountsByRecipe = {};
  String? _token;
  String? _errorMessage;
  String _activeSearch = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final token = await AuthStorage.getToken();
    if (!mounted) return;

    setState(() {
      _token = token;
      _isLoading = false;
    });

    if (token != null && token.isNotEmpty) {
      await _loadFavorites(token: token);
    }
  }

  Future<void> _loadFavorites({String? token, String? search}) async {
    final authToken = token ?? _token;
    if (authToken == null || authToken.isEmpty) return;

    final normalizedSearch = (search ?? _searchController.text).trim();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _activeSearch = normalizedSearch;
    });

    try {
      final favorites = await _favoriteService.getFavorites(
        token: authToken,
        search: normalizedSearch,
      );
      var ingredientCounts = <int, int>{};
      try {
        final recipes = await _recipeService.getRecipes();
        ingredientCounts = {
          for (final recipe in recipes)
            if (recipe.id != null) recipe.id!: recipe.ingredients.length,
        };
      } catch (_) {
        // Fall back to ingredients embedded in the favorite response.
      }
      if (!mounted) return;
      setState(() {
        _favorites = favorites;
        _ingredientCountsByRecipe = ingredientCounts;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = _friendlyError(error));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _friendlyError(Object error) {
    if (error is ApiException && error.statusCode == 401) {
      return 'Sesi login tidak valid. Silakan login kembali.';
    }
    return 'Favorites gagal dimuat. Periksa koneksi lalu coba lagi.';
  }

  Future<void> _openLogin() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => LoginPage(
          onLoginSuccess: () {
            Navigator.of(context).pop();
            _initialize();
          },
        ),
      ),
    );
  }

  Future<void> _editNote(Favorite favorite) async {
    final controller = TextEditingController(text: favorite.personalNote);
    final updatedNote = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFFFFF8E7),
        title: const Text(
          'Edit Personal Notes',
          style: TextStyle(color: _titleColor, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(favorite.recipe.name, style: const TextStyle(color: _muted)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              minLines: 4,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: 'Personal Notes',
                hintText: 'Example: Use less salt and add a little chili...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _green, width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _darkGreen),
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Save Notes'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (updatedNote == null || _token == null) return;
    setState(() => _busyFavoriteIds.add(favorite.id));

    try {
      final updated = await _favoriteService.updateFavoriteNote(
        favoriteId: favorite.id,
        personalNote: updatedNote,
        token: _token!,
      );
      if (!mounted) return;
      setState(() {
        final index = _favorites.indexWhere((item) => item.id == favorite.id);
        if (index != -1) _favorites[index] = updated;
      });
      _showMessage('Catatan berhasil diperbarui.');
    } catch (error) {
      if (mounted) _showMessage(_friendlyError(error), isError: true);
    } finally {
      if (mounted) setState(() => _busyFavoriteIds.remove(favorite.id));
    }
  }

  Future<void> _removeFavorite(Favorite favorite) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove favorite?'),
        content: Text('Remove "${favorite.recipe.name}" from your favorites?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _darkRed),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.favorite),
            label: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true || _token == null) return;
    setState(() => _busyFavoriteIds.add(favorite.id));

    try {
      await _favoriteService.deleteFavorite(
        favoriteId: favorite.id,
        token: _token!,
      );
      if (!mounted) return;
      setState(() => _favorites.removeWhere((item) => item.id == favorite.id));
      _showMessage('Resep dihapus dari favorites.');
    } catch (error) {
      if (mounted) _showMessage(_friendlyError(error), isError: true);
    } finally {
      if (mounted) setState(() => _busyFavoriteIds.remove(favorite.id));
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    showTopSnackBar(
      context,
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? _darkRed : _darkGreen,
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _favoriteService.close();
    _recipeService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showSearch = _favorites.isNotEmpty || _activeSearch.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHero(showSearch),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildHero(bool showSearch) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.section,
        AppSpacing.page,
        AppSpacing.section,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.cream, AppColors.heroMiddle, AppColors.heroEnd],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Favorite Recipes',
            style: AppTextStyles.pageTitle.copyWith(color: _titleColor),
          ),
          const SizedBox(height: 7),
          Text(
            'All your saved recipes in one place.',
            style: AppTextStyles.subtitle.copyWith(color: Color(0xFF4E4844)),
          ),
          if (showSearch) ...[
            const SizedBox(height: 20),
            TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) => _loadFavorites(search: value),
              decoration: InputDecoration(
                hintText: 'Search saved recipes...',
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                prefixIcon: const Icon(Icons.search, color: _darkGreen),
                suffixIcon: IconButton(
                  tooltip: 'Search recipes',
                  onPressed: () => _loadFavorites(),
                  icon: const Icon(Icons.arrow_forward, color: _darkGreen),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: const BorderSide(color: Color(0xFFDEDED7)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: const BorderSide(color: Color(0xFFDEDED7)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: const BorderSide(color: _darkGreen, width: 1.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_token == null || _token!.isEmpty) return _buildLoginState();
    if (_isLoading && _favorites.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: _darkGreen));
    }
    if (_errorMessage != null && _favorites.isEmpty) {
      return _buildErrorState();
    }
    if (_favorites.isEmpty) return _buildEmptyState();

    return RefreshIndicator(
      color: _darkGreen,
      onRefresh: () => _loadFavorites(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 900 ? 3 : 2;
          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.section,
              AppSpacing.page,
              144,
            ),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: AppSpacing.item,
              mainAxisSpacing: AppSpacing.item,
              mainAxisExtent: 450,
            ),
            itemCount: _favorites.length,
            itemBuilder: (context, index) => _buildFavoriteCard(
              _favorites[index],
              isBusy: _busyFavoriteIds.contains(_favorites[index].id),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFavoriteCard(Favorite favorite, {required bool isBusy}) {
    final recipe = favorite.recipe;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: Colors.white,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 160,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty)
                  Image.network(
                    recipe.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _imagePlaceholder(),
                  )
                else
                  _imagePlaceholder(),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 1,
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: 'Remove from favorites',
                        onPressed: isBusy
                            ? null
                            : () => _removeFavorite(favorite),
                        color: const Color(0xFFA92415),
                        icon: isBusy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.favorite, size: 20),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildRating(favorite),
                  const SizedBox(height: 9),
                  Text(
                    recipe.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 9),
                  if (recipe.category != null &&
                      recipe.category!.trim().isNotEmpty)
                    Text(
                      recipe.category!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  const SizedBox(height: 7),
                  Text(
                    '${_ingredientCountsByRecipe[recipe.id] ?? recipe.ingredients.length} Ingredients',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.forest,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Personal Notes',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: isBusy ? null : () => _editNote(favorite),
                        icon: const Icon(Icons.edit, size: 12),
                        label: const Text('Edit'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _darkRed,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 5,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 74),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _noteBackground,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.topLeft,
                    child: Text(
                      favorite.personalNote.trim().isEmpty
                          ? 'No notes yet. Click Edit to add one.'
                          : favorite.personalNote,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _darkRed,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: () => Navigator.push<void>(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => RecipeDetailPage(recipe: recipe),
                        ),
                      ),
                      child: const Text(
                        'View Recipe',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRating(Favorite favorite) {
    if (favorite.reviewCount == 0) {
      return const Row(
        children: [
          Icon(Icons.star, size: 14, color: Color(0xFFD9D2C4)),
          SizedBox(width: 4),
          Text(
            'Belum ada ulasan',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
        ],
      );
    }

    return Row(
      children: [
        const Icon(Icons.star, size: 14, color: Color(0xFF8B7134)),
        const SizedBox(width: 4),
        if (favorite.avgRating != null)
          Text(
            favorite.avgRating!.toStringAsFixed(1),
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
              fontSize: 10,
            ),
          ),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            '(${favorite.reviewCount} ulasan)',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
        ),
      ],
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: const Color(0xFFD6E9DF),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.restaurant_menu, size: 42, color: _darkGreen),
          SizedBox(height: 8),
          Text('Recipe image unavailable', textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final isSearchEmpty = _activeSearch.isNotEmpty;
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSearchEmpty ? Icons.search_off : Icons.favorite_border,
              size: 62,
              color: const Color(0xFFA92415),
            ),
            const SizedBox(height: 16),
            Text(
              isSearchEmpty ? 'No recipes found' : 'No favorite recipes yet',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _titleColor,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isSearchEmpty ? 'No favorites match "$_activeSearch".' : 'Explore the recipe catalog and save recipes you would like to cook later.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, height: 1.5),
            ),
            if (isSearchEmpty) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  _loadFavorites(search: '');
                },
                child: const Text('Clear Search'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLoginState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 56, color: _darkGreen),
            const SizedBox(height: 16),
            const Text(
              'Login to view your favorites',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _darkGreen),
              onPressed: _openLogin,
              child: const Text('Login'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 52, color: _darkRed),
            const SizedBox(height: 12),
            Text(_errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => _loadFavorites(),
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
