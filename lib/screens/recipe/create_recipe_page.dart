import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:leftover_mobile/models/recipe.dart';
import 'package:leftover_mobile/services/api_client.dart';
import 'package:leftover_mobile/services/recipe/recipe_service.dart';
import 'package:leftover_mobile/theme/app_design.dart';
import 'package:leftover_mobile/widgets/top_snack_bar.dart';

class CreateRecipePage extends StatefulWidget {
  const CreateRecipePage({super.key, this.token, this.recipe});

  final String? token;
  final Recipe? recipe;

  @override
  State<CreateRecipePage> createState() => _CreateRecipePageState();
}

class _CreateRecipePageState extends State<CreateRecipePage> {
  final _formKey = GlobalKey<FormState>();
  final RecipeService _recipeService = RecipeService();

  // Recipe information controllers
  final _nameController = TextEditingController();
  final _alternateNameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _areaController = TextEditingController();
  final _countryController = TextEditingController();

  // Recipe detail controllers
  final _instructionsController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _youtubeUrlController = TextEditingController();
  final _tagsController = TextEditingController();

  // Dynamic ingredient controllers
  final List<TextEditingController> _ingredientNameControllers = [
    TextEditingController(),
  ];

  final List<TextEditingController> _ingredientMeasureControllers = [
    TextEditingController(),
  ];

  bool _isSubmitting = false;

  static const Color _primaryGreen = Color(0xFF315D47);

  bool get _isEditMode => widget.recipe != null;

  @override
  void initState() {
    super.initState();

    final recipe = widget.recipe;

    // Jika tidak ada recipe, berarti mode Create.
    if (recipe == null) return;

    // Isi Recipe Information
    _nameController.text = recipe.name;
    _alternateNameController.text = recipe.alternateName ?? '';
    _categoryController.text = recipe.category ?? '';
    _areaController.text = recipe.area ?? '';
    _countryController.text = recipe.country ?? '';

    // Isi Recipe Details
    _instructionsController.text = recipe.instructions ?? '';
    _imageUrlController.text = recipe.imageUrl ?? '';
    _youtubeUrlController.text = recipe.youtubeUrl ?? '';
    _tagsController.text = recipe.tags ?? '';

    // Isi Ingredients
    if (recipe.ingredients.isNotEmpty) {
      // Hapus controller kosong bawaan form.
      for (final controller in _ingredientNameControllers) {
        controller.dispose();
      }

      for (final controller in _ingredientMeasureControllers) {
        controller.dispose();
      }

      _ingredientNameControllers.clear();
      _ingredientMeasureControllers.clear();

      // Buat controller berdasarkan ingredients resep.
      for (final ingredient in recipe.ingredients) {
        _ingredientNameControllers.add(
          TextEditingController(text: ingredient.name),
        );

        _ingredientMeasureControllers.add(
          TextEditingController(text: ingredient.measure ?? ''),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _alternateNameController.dispose();
    _categoryController.dispose();
    _areaController.dispose();
    _countryController.dispose();
    _instructionsController.dispose();
    _imageUrlController.dispose();
    _youtubeUrlController.dispose();
    _tagsController.dispose();

    for (final controller in _ingredientNameControllers) {
      controller.dispose();
    }

    for (final controller in _ingredientMeasureControllers) {
      controller.dispose();
    }

    _recipeService.close();
    super.dispose();
  }

  void _addIngredient() {
    setState(() {
      _ingredientNameControllers.add(TextEditingController());
      _ingredientMeasureControllers.add(TextEditingController());
    });
  }

  void _removeIngredient(int index) {
    if (_ingredientNameControllers.length == 1) return;

    setState(() {
      _ingredientNameControllers[index].dispose();
      _ingredientMeasureControllers[index].dispose();

      _ingredientNameControllers.removeAt(index);
      _ingredientMeasureControllers.removeAt(index);
    });
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    String? hint,
    bool required = false,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.content),
      child: TextFormField(
        key: ValueKey(label),
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: required
            ? (value) {
                debugPrint('Validating $label: "$value"');

                if (value == null || value.trim().isEmpty) {
                  return '$label is required';
                }

                return null;
              }
            : null,
        decoration: InputDecoration(
          labelText: required ? '$label *' : label,
          hintText: hint,
          alignLabelWithHint: maxLines > 1,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.content,
        bottom: AppSpacing.content,
      ),
      child: Text(
        title,
        style: GoogleFonts.montserrat(
          textStyle: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: _primaryGreen,
          ),
        ),
      ),
    );
  }

  Widget _buildIngredientFields() {
    return Column(
      children: List.generate(_ingredientNameControllers.length, (index) {
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ingredient ${index + 1}',
                        style: GoogleFonts.montserrat(
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove ingredient',
                      onPressed: _ingredientNameControllers.length > 1
                          ? () => _removeIngredient(index)
                          : null,
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                    ),
                  ],
                ),
                TextFormField(
                  controller: _ingredientNameControllers[index],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingredient name is required';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Ingredient name *',
                    hintText: 'Example: Flour',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _ingredientMeasureControllers[index],
                  decoration: const InputDecoration(
                    labelText: 'Measure',
                    hintText: 'Example: 200 grams',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Measure is required';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Future<void> _submitRecipe() async {
    debugPrint('=== FORM VALIDATION START ===');

    final isValid = _formKey.currentState!.validate();

    debugPrint('FORM VALID: $isValid');

    if (!isValid) return;

    final token = widget.token;

    if (token == null || token.trim().isEmpty) {
      showTopSnackBar(
        context,
        const SnackBar(
          content: Text('Please log in before creating a recipe.'),
        ),
      );
      return;
    }

    final ingredients = List.generate(_ingredientNameControllers.length, (
      index,
    ) {
      return RecipeIngredient(
        name: _ingredientNameControllers[index].text.trim(),
        measure: _ingredientMeasureControllers[index].text.trim().isEmpty
            ? null
            : _ingredientMeasureControllers[index].text.trim(),
      );
    });

    final recipe = Recipe(
      name: _nameController.text.trim(),
      alternateName: _alternateNameController.text.trim().isEmpty
          ? null
          : _alternateNameController.text.trim(),
      category: _categoryController.text.trim().isEmpty
          ? null
          : _categoryController.text.trim(),
      area: _areaController.text.trim().isEmpty
          ? null
          : _areaController.text.trim(),
      country: _countryController.text.trim().isEmpty
          ? null
          : _countryController.text.trim(),
      instructions: _instructionsController.text.trim().isEmpty
          ? null
          : _instructionsController.text.trim(),
      imageUrl: _imageUrlController.text.trim().isEmpty
          ? null
          : _imageUrlController.text.trim(),
      youtubeUrl: _youtubeUrlController.text.trim().isEmpty
          ? null
          : _youtubeUrlController.text.trim(),
      tags: _tagsController.text.trim().isEmpty
          ? null
          : _tagsController.text.trim(),
      ingredients: ingredients,
    );

    setState(() {
      _isSubmitting = true;
    });

    try {
      if (_isEditMode) {
        final existingRecipe = widget.recipe!;

        if (existingRecipe.id == null) {
          throw Exception('Recipe ID is missing.');
        }

        await _recipeService.updateRecipe(
          id: existingRecipe.id!,
          recipe: recipe,
          token: token,
        );
      } else {
        await _recipeService.createRecipe(recipe: recipe, token: token);
      }

      if (!mounted) return;

      showTopSnackBar(
        context,
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Recipe updated successfully!'
                : 'Recipe created successfully!',
          ),
        ),
      );

      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;

      showTopSnackBar(
        context,
        SnackBar(
          content: Text(
            'Failed to create recipe (${error.statusCode}): ${error.message}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      showTopSnackBar(
        context,
        SnackBar(
          content: Text('An unexpected error occurred: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Recipe' : 'Create Recipe'),
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.disabled,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionTitle('Recipe Information'),

              _buildTextField(
                label: 'Recipe Name',
                controller: _nameController,
                hint: 'Enter recipe name',
                required: true,
              ),
              _buildTextField(
                label: 'Alternate Name',
                controller: _alternateNameController,
                required: true,
              ),
              _buildTextField(
                label: 'Category',
                controller: _categoryController,
                required: true,
              ),
              _buildTextField(
                label: 'Area / Origin',
                controller: _areaController,
                required: true,
              ),
              _buildTextField(
                label: 'Country',
                controller: _countryController,
                required: true,
              ),

              _buildSectionTitle('Recipe Details'),

              _buildTextField(
                label: 'Instructions',
                controller: _instructionsController,
                hint: 'Write the cooking instructions...',
                required: true,
                maxLines: 5,
              ),
              _buildTextField(
                label: 'Image URL',
                controller: _imageUrlController,
                keyboardType: TextInputType.url,
              ),
              _buildTextField(
                label: 'YouTube URL',
                controller: _youtubeUrlController,
                keyboardType: TextInputType.url,
              ),
              _buildTextField(
                label: 'Tags',
                controller: _tagsController,
                required: true,
              ),

              _buildSectionTitle('Ingredients'),

              const Text(
                'Add the ingredients and their measurements.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 12),

              _buildIngredientFields(),

              OutlinedButton.icon(
                onPressed: _addIngredient,
                icon: const Icon(Icons.add),
                label: const Text('Add Ingredient'),
              ),

              const SizedBox(height: 28),

              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submitRecipe,
                  icon: _isSubmitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    _isSubmitting
                        ? 'Saving...'
                        : (_isEditMode ? 'Save Changes' : 'Save Recipe'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
