import 'package:flutter/material.dart';
import 'package:leftover_mobile/models/recipe.dart';
import 'package:leftover_mobile/widgets/review_section.dart';

class RecipeDetailPage extends StatelessWidget {
  const RecipeDetailPage({super.key, required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Resep')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Recipe Image
            if (recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty)
              Image.network(
                recipe.imageUrl!,
                width: double.infinity,
                height: 250,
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
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Recipe Name
                  Text(
                    recipe.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Recipe Information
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

                  const SizedBox(height: 28),

                  // Ingredients Section
                  const Text(
                    'Ingredients',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 12),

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
                                style: const TextStyle(fontSize: 15),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 28),

                  // Instructions Section
                  const Text(
                    'Instructions',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    recipe.instructions == null || recipe.instructions!.isEmpty
                        ? 'No instructions available.'
                        : recipe.instructions!,
                    style: const TextStyle(fontSize: 15, height: 1.6),
                  ),

                  const SizedBox(height: 28),

                  // YouTube Link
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
                      ReviewSection(recipeId: recipe.id!),
                ],
              ),
            ),
          ],
        ),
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
