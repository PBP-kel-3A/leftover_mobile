import 'package:flutter/material.dart';
import 'package:leftover_mobile/services/login_navigation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:leftover_mobile/models/recipe.dart';
import 'package:leftover_mobile/services/favorite_service.dart';
import 'package:leftover_mobile/theme/app_design.dart';
import 'package:leftover_mobile/services/auth_storage.dart';
import 'package:leftover_mobile/services/recipe/recipe_service.dart';
import 'package:leftover_mobile/screens/recipe/create_recipe_page.dart';
import 'package:leftover_mobile/widgets/review_section.dart';

class RecipeDetailPage extends StatefulWidget {
  const RecipeDetailPage({super.key, required this.recipe});

  final Recipe recipe;

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  final RecipeService _recipeService = RecipeService();
  final FavoriteService _favoriteService = FavoriteService();

  String? _token;
  int? _favoriteId;
  bool _canManageRecipe = false;
  bool _isLoadingAuth = true;
  bool _isDeleting = false;
  bool _isTogglingFavorite = false;
  bool _isLoadingFavoriteStatus = true;

  Recipe get recipe => widget.recipe;

  @override
  void initState() {
    super.initState();
    _loadAuthData();
  }

  Future<void> _loadAuthData() async {
    final token = await AuthStorage.getToken();
    final isStaff = await AuthStorage.isStaff();
    final isSuperuser = await AuthStorage.isSuperuser();

    if (!mounted) return;

    setState(() {
      _token = token;
      _canManageRecipe = isStaff || isSuperuser;
      _isLoadingAuth = false;
    });
    if (token != null && token.isNotEmpty && recipe.id != null) {
      await _loadFavoriteStatus(token);
    } else if (mounted) {
      setState(() => _isLoadingFavoriteStatus = false);
    }
  }

  Future<void> _loadFavoriteStatus(String token) async {
    try {
      final favorites = await _favoriteService.getFavorites(token: token);
      int? favoriteId;
      for (final favorite in favorites) {
        if (favorite.recipe.id == recipe.id) {
          favoriteId = favorite.id;
          break;
        }
      }
      if (mounted) setState(() => _favoriteId = favoriteId);
    } catch (_) {
      // POST is idempotent, so the button remains safe if this lookup fails.
    } finally {
      if (mounted) setState(() => _isLoadingFavoriteStatus = false);
    }
  }

  Future<void> _toggleFavorite() async {
    final token = _token;
    final recipeId = recipe.id;
    if (token == null || token.isEmpty) {
      final loggedIn = await openLoginForResult(context);
      if (!mounted || !loggedIn) return;
      await _loadAuthData();
      // Return to the same recipe; let the user confirm the favorite action.
      return;
    }
    if (recipeId == null || _isTogglingFavorite) return;

    setState(() => _isTogglingFavorite = true);
    try {
      final favoriteId = _favoriteId;
      if (favoriteId != null) {
        await _favoriteService.deleteFavorite(
          favoriteId: favoriteId,
          token: token,
        );
        if (!mounted) return;
        setState(() => _favoriteId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recipe removed from favorites.')),
        );
      } else {
        final favorite = await _favoriteService.addFavorite(
          recipeId: recipeId,
          token: token,
        );
        if (!mounted) return;
        setState(() => _favoriteId = favorite.id);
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
      if (mounted) setState(() => _isTogglingFavorite = false);
    }
  }

  Future<void> _editRecipe() async {
    if (_token == null || recipe.id == null) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => CreateRecipePage(token: _token, recipe: recipe),
      ),
    );

    if (result == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _deleteRecipe() async {
    if (_token == null || recipe.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Recipe'),
        content: Text('Are you sure you want to delete "${recipe.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Yes, Delete'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      await _recipeService.deleteRecipe(id: recipe.id!, token: _token!);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Recipe deleted successfully!'),
          backgroundColor: Color(0xFF315D47),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isDeleting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete recipe: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _recipeService.close();
    _favoriteService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recipe details')),
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty)
                  Image.network(
                    recipe.imageUrl!,
                    width: double.infinity,
                    height: 232,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const SizedBox(
                        height: 250,
                        child: Center(
                          child: Icon(Icons.broken_image_outlined, size: 56),
                        ),
                      );
                    },
                  ),

                Padding(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(recipe.name, style: AppTextStyles.pageTitle),

                      const SizedBox(height: 16),

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (recipe.category != null)
                            _InfoChip(
                              icon: Icons.restaurant,
                              label: recipe.category!,
                            ),
                          if (recipe.area != null)
                            _InfoChip(icon: Icons.public, label: recipe.area!),
                          if (recipe.country != null)
                            _InfoChip(icon: Icons.flag, label: recipe.country!),
                        ],
                      ),

                      OutlinedButton.icon(
                        onPressed:
                            _isLoadingAuth ||
                                _isLoadingFavoriteStatus ||
                                _isTogglingFavorite ||
                                _isDeleting
                            ? null
                            : _toggleFavorite,
                        icon: _isTogglingFavorite || _isLoadingFavoriteStatus
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                _favoriteId == null
                                    ? Icons.favorite_border
                                    : Icons.favorite,
                                color: _favoriteId == null
                                    ? const Color(0xFF315D47)
                                    : const Color(0xFFA92415),
                              ),
                        label: Text(
                          _favoriteId == null
                              ? 'Add to Favorites'
                              : 'Remove from Favorites',
                        ),
                      ),

                      // Admin / Staff Recipe Actions
                      if (!_isLoadingAuth && _canManageRecipe) ...[
                        const SizedBox(height: 24),

                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 48,
                                child: ElevatedButton.icon(
                                  onPressed: _isDeleting ? null : _editRecipe,
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Edit Recipe'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF315D47),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 12),

                            Expanded(
                              child: SizedBox(
                                height: 48,
                                child: ElevatedButton.icon(
                                  onPressed: _isDeleting ? null : _deleteRecipe,
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Delete Recipe'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red.shade700,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: AppSpacing.section),

                      Text(
                        'Ingredients',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                          color: AppColors.forest,
                        ),
                      ),

                      const SizedBox(height: AppSpacing.content),

                      if (recipe.ingredients.isEmpty)
                        const Text('No ingredients available.')
                      else
                        ...recipe.ingredients.map(
                          (ingredient) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle_outline,
                                  size: 20,
                                  color: Color(0xFF315D47),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    ingredient.measure == null ||
                                            ingredient.measure!.isEmpty
                                        ? ingredient.name
                                        : '${ingredient.name} - ${ingredient.measure}',
                                    style: AppTextStyles.theme.bodyLarge,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      const SizedBox(height: AppSpacing.section),

                      Text(
                        'Instructions',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                          color: AppColors.forest,
                        ),
                      ),

                      const SizedBox(height: AppSpacing.content),

                      Text(
                        recipe.instructions == null ||
                                recipe.instructions!.isEmpty
                            ? 'No instructions available.'
                            : recipe.instructions!,
                        style: AppTextStyles.theme.bodyLarge,
                      ),

                      const SizedBox(height: AppSpacing.section),

                      if (recipe.youtubeUrl != null &&
                          recipe.youtubeUrl!.isNotEmpty)
                        SelectableText(
                          'YouTube: ${recipe.youtubeUrl}',
                          style: const TextStyle(
                            color: Color(0xFF315D47),
                            decoration: TextDecoration.underline,
                          ),
                        ),

                      if (recipe.id != null)
                        ReviewSection(
                          recipeId: recipe.id!,
                          onAuthenticated: _loadAuthData,
                          authToken: _token,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (_isDeleting)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      backgroundColor: const Color(0xFFE8F0EA),
      side: BorderSide.none,
    );
  }
}
