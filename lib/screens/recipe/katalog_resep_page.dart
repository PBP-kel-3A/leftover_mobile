import 'package:flutter/material.dart';
import 'package:leftover_mobile/models/recipe.dart';
import 'package:leftover_mobile/services/api_client.dart';
import 'package:leftover_mobile/screens/recipe/recipe_detail_page.dart';

class KatalogResepPage extends StatefulWidget {
  const KatalogResepPage({super.key});

  @override
  State<KatalogResepPage> createState() => _KatalogResepPageState();
}

class _KatalogResepPageState extends State<KatalogResepPage> {
  final ApiClient _apiClient = ApiClient();

  late Future<List<Recipe>> _recipesFuture;

  @override
  void initState() {
    super.initState();

    // Request dijalankan ketika halaman pertama kali dibuat.
    _recipesFuture = _apiClient.getRecipes();
  }

  Future<void> _reloadRecipes() async {
    final future = _apiClient.getRecipes();

    setState(() {
      _recipesFuture = future;
    });

    // Error akan ditampilkan oleh FutureBuilder.
    // Di sini kita tangani agar RefreshIndicator tidak menerima
    // Future yang berakhir dengan exception.
    try {
      await future;
    } catch (_) {
      // Error ditangani pada snapshot.hasError.
    }
  }

  @override
  void dispose() {
    _apiClient.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Katalog Resep')),
      body: FutureBuilder<List<Recipe>>(
        future: _recipesFuture,
        builder: (context, snapshot) {
          // 1. Loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. Error state
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Gagal memuat resep.',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _reloadRecipes,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final recipes = snapshot.data ?? const <Recipe>[];

          // 3. Empty state
          if (recipes.isEmpty) {
            return RefreshIndicator(
              onRefresh: _reloadRecipes,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 180),
                  Icon(Icons.restaurant_menu, size: 56, color: Colors.grey),
                  SizedBox(height: 16),
                  Center(
                    child: Text(
                      'Belum ada resep tersedia.',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            );
          }

          // 4. Success state
          return RefreshIndicator(
            onRefresh: _reloadRecipes,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: recipes.length,
              itemBuilder: (context, index) {
                final recipe = recipes[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              RecipeDetailPage(recipe: recipe),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (recipe.imageUrl != null &&
                            recipe.imageUrl!.isNotEmpty)
                          Image.network(
                            recipe.imageUrl!,
                            width: double.infinity,
                            height: 180,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const SizedBox(
                                height: 180,
                                child: Center(
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    size: 48,
                                  ),
                                ),
                              );
                            },
                          ),

                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                recipe.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (recipe.category != null)
                                Text('Kategori: ${recipe.category}'),
                              if (recipe.area != null)
                                Text('Asal: ${recipe.area}'),
                              const SizedBox(height: 8),
                              Text(
                                '${recipe.ingredients.length} bahan',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
