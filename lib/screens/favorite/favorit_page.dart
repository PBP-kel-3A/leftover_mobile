import 'package:flutter/material.dart';
import 'package:leftover_mobile/models/favorite.dart';
import 'package:leftover_mobile/screens/recipe/recipe_detail_page.dart';
import 'package:leftover_mobile/screens/login_page.dart';
import 'package:leftover_mobile/services/api_client.dart';
import 'package:leftover_mobile/services/auth_storage.dart';
import 'package:leftover_mobile/services/favorite_service.dart';

class FavoritPage extends StatefulWidget {
  const FavoritPage({super.key});

  @override
  State<FavoritPage> createState() => _FavoritPageState();
}

class _FavoritPageState extends State<FavoritPage> {
  static const _darkGreen = Color(0xFF264736);
  static const _green = Color(0xFF76A088);
  static const _darkRed = Color(0xFF8A1C11);
  static const _titleColor = Color(0xFF5D0F08);
  static const _ink = Color(0xFF2A2522);
  static const _muted = Color(0xFF6E6660);
  static const _noteBackground = Color(0xFFF8F6F1);

  final FavoriteService _favoriteService = FavoriteService();
  final TextEditingController _searchController = TextEditingController();
  final Set<int> _busyFavoriteIds = {};

  List<Favorite> _favorites = [];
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
      if (!mounted) return;
      setState(() => _favorites = favorites);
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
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
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF8F5EC), Color(0xFFC9D8C9), Color(0xFF7BA986)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Favorite Recipes',
            style: TextStyle(
              color: _titleColor,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'All your saved recipes in one place.',
            style: TextStyle(color: Color(0xFF4E4844), fontSize: 15),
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
          final columns = constraints.maxWidth >= 900
              ? 3
              : constraints.maxWidth >= 600
              ? 2
              : 1;
          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 28),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 16,
              mainAxisSpacing: 18,
              mainAxisExtent: 468,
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
      elevation: 3,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xFFE6E2E1)),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 190,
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
                  top: 12,
                  right: 12,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: IconButton(
                      tooltip: 'Remove from favorites',
                      onPressed: isBusy
                          ? null
                          : () => _removeFavorite(favorite),
                      color: const Color(0xFFA92415),
                      icon: isBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.favorite),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildRating(favorite),
                  const SizedBox(height: 7),
                  Text(
                    recipe.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF3F2520),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _noteBackground,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Personal Notes',
                                style: TextStyle(
                                  color: _titleColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: isBusy
                                  ? null
                                  : () => _editNote(favorite),
                              style: TextButton.styleFrom(
                                foregroundColor: _darkGreen,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                minimumSize: const Size(40, 30),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Edit'),
                            ),
                          ],
                        ),
                        Text(
                          favorite.personalNote.trim().isEmpty
                              ? 'No notes yet. Click Edit to add one.'
                              : favorite.personalNote,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _darkRed,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.push<void>(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => RecipeDetailPage(recipe: recipe),
                        ),
                      ),
                      child: const Text('View Recipe'),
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
          Icon(Icons.star, size: 18, color: Color(0xFFD1D5DB)),
          SizedBox(width: 6),
          Text('No reviews yet', style: TextStyle(color: _muted, fontSize: 12)),
        ],
      );
    }

    return Row(
      children: [
        const Icon(Icons.star, size: 18, color: Color(0xFFE5A000)),
        const SizedBox(width: 5),
        if (favorite.avgRating != null)
          Text(
            favorite.avgRating!.toStringAsFixed(1),
            style: const TextStyle(
              color: Color(0xFF3F2520),
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            '(${favorite.reviewCount} ${favorite.reviewCount == 1 ? 'review' : 'reviews'})',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 12),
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
