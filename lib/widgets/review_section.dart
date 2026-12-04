import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:leftover_mobile/config.dart';
import 'package:leftover_mobile/models/review.dart';

class ReviewSection extends StatefulWidget {
  final int recipeId;

  const ReviewSection({super.key, required this.recipeId});

  @override
  State<ReviewSection> createState() => _ReviewSectionState();
}

class _ReviewSectionState extends State<ReviewSection> {
  List<Review> _reviews = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchReviews());
  }

  Future<void> _fetchReviews() async {
    final request = context.read<CookieRequest>();
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response =
          await request.get('$reviewsUrl?recipe=${widget.recipeId}');
      if (!mounted) return;

      if (response is List) {
        setState(() {
          _reviews = response
              .map((item) => Review.fromJson(item as Map<String, dynamic>))
              .toList();
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Failed to load reviews: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showImagePreview(String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black87,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showReviewFormDialog({Review? existingReview}) async {
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in from the Profile tab to write a review.'),
          backgroundColor: Color(0xFF7A1A0F),
        ),
      );
      return;
    }

    final isEdit = existingReview != null;
    int selectedRating = existingReview?.rating ?? 5;
    final commentController =
        TextEditingController(text: existingReview?.comment ?? '');
    bool isSubmitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEdit ? 'Edit Review' : 'Write a Review'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final star = index + 1;
                      return IconButton(
                        icon: Icon(
                          star <= selectedRating
                              ? Icons.star
                              : Icons.star_border,
                          color: Colors.amber,
                          size: 32,
                        ),
                        onPressed: () =>
                            setDialogState(() => selectedRating = star),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Share your cooking experience...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      isSubmitting ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          setDialogState(() => isSubmitting = true);
                          try {
                            if (isEdit) {
                              final res = await request.postJson(
                                '$reviewsUrl${existingReview.id}/edit/',
                                jsonEncode({
                                  'rating': selectedRating,
                                  'comment': commentController.text.trim(),
                                }),
                              );
                              if (res is Map && res.containsKey('detail')) {
                                throw Exception(res['detail'].toString());
                              }
                            } else {
                              final res = await request.postJson(
                                reviewsUrl,
                                jsonEncode({
                                  'recipe': widget.recipeId,
                                  'rating': selectedRating,
                                  'comment': commentController.text.trim(),
                                }),
                              );
                              if (res is Map && !res.containsKey('id')) {
                                final errorMsg = res['detail'] ??
                                    res['non_field_errors'] ??
                                    res.values.first;
                                throw Exception(errorMsg.toString());
                              }
                            }

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                            if (this.context.mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isEdit
                                        ? 'Review updated successfully!'
                                        : 'Review submitted successfully!',
                                  ),
                                  backgroundColor: const Color(0xFF264736),
                                ),
                              );
                            }
                            await _fetchReviews();
                          } catch (e) {
                            if (this.context.mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to save review: $e'),
                                  backgroundColor: const Color(0xFF7A1A0F),
                                ),
                              );
                            }
                          } finally {
                            if (dialogContext.mounted) {
                              setDialogState(() => isSubmitting = false);
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF335F49),
                    foregroundColor: Colors.white,
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(isEdit ? 'Save' : 'Submit'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteReview(Review review) async {
    final request = context.read<CookieRequest>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Review'),
        content: const Text('Are you sure you want to delete this review?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7A1A0F),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final res = await request.postJson(
        '$reviewsUrl${review.id}/delete/',
        jsonEncode({}),
      );
      if (res is Map && res.containsKey('detail')) {
        throw Exception(res['detail'].toString());
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Review deleted successfully.'),
          backgroundColor: Color(0xFF264736),
        ),
      );
      await _fetchReviews();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete review: $e'),
          backgroundColor: const Color(0xFF7A1A0F),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final currentUsername = request.loggedIn
        ? request.jsonData['username']?.toString()
        : null;

    final hasReviewed = currentUsername != null &&
        _reviews.any((r) => r.username == currentUsername);

    final avgRating = _reviews.isEmpty
        ? 0.0
        : _reviews.map((r) => r.rating).reduce((a, b) => a + b) /
            _reviews.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 36),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reviews & Ratings',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                if (_reviews.isNotEmpty)
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '${avgRating.toStringAsFixed(1)} (${_reviews.length} ${_reviews.length == 1 ? 'review' : 'reviews'})',
                        style: const TextStyle(color: Color(0xFF71655F)),
                      ),
                    ],
                  ),
              ],
            ),
            if (!hasReviewed)
              ElevatedButton.icon(
                onPressed: () => _showReviewFormDialog(),
                icon: const Icon(Icons.rate_review, size: 18),
                label: const Text('Write a Review'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF335F49),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else if (_error != null)
          Text(_error!, style: const TextStyle(color: Colors.red))
        else if (_reviews.isEmpty)
          const Text(
            'No reviews yet. Be the first to review this recipe!',
            style: TextStyle(color: Color(0xFF71655F)),
          )
        else
          ..._reviews.map((review) {
            final isOwner = currentUsername != null &&
                review.username == currentUsername;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            review.username,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          review.isEdited
                              ? '${review.timeAgo} (edited)'
                              : review.timeAgo,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF71655F),
                          ),
                        ),
                        if (isOwner)
                          PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.more_vert, size: 20),
                            onSelected: (value) {
                              if (value == 'edit') {
                                _showReviewFormDialog(existingReview: review);
                              } else if (value == 'delete') {
                                _confirmDeleteReview(review);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit, size: 18),
                                    SizedBox(width: 8),
                                    Text('Edit'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete,
                                        size: 18, color: Colors.red),
                                    SizedBox(width: 8),
                                    Text('Delete',
                                        style: TextStyle(color: Colors.red)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          i < review.rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 16,
                        ),
                      ),
                    ),
                    if (review.comment.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(review.comment),
                    ],
                    if (review.images.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 80,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: review.images.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            final imgUrl = review.images[idx].image;
                            final fullUrl = imgUrl.startsWith('http')
                                ? imgUrl
                                : '$apiBaseUrl$imgUrl';
                            return GestureDetector(
                              onTap: () => _showImagePreview(fullUrl),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  fullUrl,
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
