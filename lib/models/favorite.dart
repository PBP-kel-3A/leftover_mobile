import 'package:json_annotation/json_annotation.dart';
import 'package:leftover_mobile/models/recipe.dart';

part 'favorite.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Favorite {
  const Favorite({
    required this.id,
    required this.recipe,
    this.personalNote = '',
    required this.createdAt,
    this.avgRating,
    this.reviewCount = 0,
  });

  final int id;
  final Recipe recipe;
  final String personalNote;
  final DateTime createdAt;
  final double? avgRating;
  final int reviewCount;

  factory Favorite.fromJson(Map<String, dynamic> json) =>
      _$FavoriteFromJson(json);

  Map<String, dynamic> toJson() => _$FavoriteToJson(this);
}
