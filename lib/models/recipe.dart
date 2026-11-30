import 'package:json_annotation/json_annotation.dart';

part 'recipe.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Recipe {
  const Recipe({
    this.id,
    this.mealdbId,
    required this.name,
    this.alternateName,
    this.category,
    this.area,
    this.country,
    this.instructions,
    this.imageUrl,
    this.youtubeUrl,
    this.tags,
    this.sourceUrl,
    this.imageSource,
    this.creativeCommonsConfirmed,
    this.dateModified,
    this.createdBy,
    this.ingredients = const [],
  });

  final int? id;
  final String? mealdbId;
  final String name;
  final String? alternateName;
  final String? category;
  final String? area;
  final String? country;
  final String? instructions;
  final String? imageUrl;
  final String? youtubeUrl;
  final String? tags;
  final String? sourceUrl;
  final String? imageSource;
  final String? creativeCommonsConfirmed;
  final DateTime? dateModified;
  final int? createdBy;
  final List<RecipeIngredient> ingredients;

  factory Recipe.fromJson(Map<String, dynamic> json) => _$RecipeFromJson(json);

  Map<String, dynamic> toJson() => _$RecipeToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class RecipeIngredient {
  const RecipeIngredient({required this.name, this.measure});

  final String name;
  final String? measure;

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) =>
      _$RecipeIngredientFromJson(json);

  Map<String, dynamic> toJson() => _$RecipeIngredientToJson(this);
}
