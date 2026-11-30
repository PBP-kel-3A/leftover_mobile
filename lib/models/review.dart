class ReviewImage {
  final int id;
  final String image;

  ReviewImage({required this.id, required this.image});

  factory ReviewImage.fromJson(Map<String, dynamic> json) {
    return ReviewImage(
      id: json['id'] as int,
      image: json['image'] as String,
    );
  }
}

class Review {
  final int id;
  final int recipe;
  final int user;
  final String username;
  final int rating;
  final String comment;
  final List<ReviewImage> images;
  final bool isEdited;
  final String timeAgo;

  Review({
    required this.id,
    required this.recipe,
    required this.user,
    required this.username,
    required this.rating,
    required this.comment,
    required this.images,
    required this.isEdited,
    required this.timeAgo,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id'] as int,
      recipe: json['recipe'] as int,
      user: json['user'] as int,
      username: json['username'] as String? ?? 'Anonymous',
      rating: json['rating'] as int,
      comment: json['comment'] as String? ?? '',
      images: (json['images'] as List<dynamic>? ?? [])
          .map((e) => ReviewImage.fromJson(e as Map<String, dynamic>))
          .toList(),
      isEdited: json['is_edited'] as bool? ?? false,
      timeAgo: json['time_ago'] as String? ?? '',
    );
  }
}