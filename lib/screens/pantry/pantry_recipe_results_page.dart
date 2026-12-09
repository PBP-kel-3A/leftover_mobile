import 'package:flutter/material.dart';
import 'package:leftover_mobile/models/recipe.dart';
import 'package:leftover_mobile/screens/recipe/recipe_detail_page.dart';
import 'package:leftover_mobile/services/recipe/recipe_service.dart';
import 'package:leftover_mobile/theme/app_design.dart';

/// Resep dari katalog yang memakai semua [keywords] bahan pantry.
class PantryRecipeResultsPage extends StatefulWidget {
  const PantryRecipeResultsPage({
    super.key,
    required this.keywords,
    this.skipped = const [],
  });

  final List<String> keywords;
  final List<String> skipped;

  @override
  State<PantryRecipeResultsPage> createState() =>
      _PantryRecipeResultsPageState();
}

class _PantryRecipeResultsPageState extends State<PantryRecipeResultsPage> {
  final RecipeService _recipeService = RecipeService();
  late Future<List<Recipe>> _recipesFuture;

  @override
  void initState() {
    super.initState();
    _recipesFuture = _recipeService.getRecipes(ingredients: widget.keywords);
  }

  @override
  void dispose() {
    _recipeService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recipes from Your Pantry')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.page,
              AppSpacing.page,
              AppSpacing.compact,
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.keywords
                  .map(
                    (k) => Chip(
                      label: Text(k),
                      avatar: const Icon(Icons.check, size: 16),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          ),
          if (widget.skipped.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Text(
                'Skipped (not in the recipe catalog): '
                '${widget.skipped.join(', ')}',
                style: const TextStyle(color: Color(0xFF7A1A0F), fontSize: 13),
              ),
            ),
          Expanded(
            child: FutureBuilder<List<Recipe>>(
              future: _recipesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('Failed to load recipes: ${snapshot.error}'),
                    ),
                  );
                }
                final recipes = snapshot.data ?? [];
                if (recipes.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No recipe uses all of these ingredients yet. '
                        'Try ticking fewer ingredients.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  itemCount: recipes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _RecipeTile(recipe: recipes[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RecipeTile extends StatelessWidget {
  const _RecipeTile({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final imageUrl = recipe.imageUrl;
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 64,
            height: 64,
            child: imageUrl != null && imageUrl.isNotEmpty
                ? Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.restaurant, size: 32),
                  )
                : const Icon(Icons.restaurant, size: 32),
          ),
        ),
        title: Text(
          recipe.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          [
            recipe.category,
            '${recipe.ingredients.length} ingredients',
          ].whereType<String>().join(' · '),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RecipeDetailPage(recipe: recipe)),
        ),
      ),
    );
  }
}
