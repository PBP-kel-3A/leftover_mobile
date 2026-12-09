import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:leftover_mobile/services/login_navigation.dart';
import 'package:leftover_mobile/services/api_client.dart';
import 'package:leftover_mobile/services/auth_storage.dart';
import 'package:leftover_mobile/config.dart';
import 'package:leftover_mobile/models/review.dart';
import 'package:leftover_mobile/theme/app_design.dart';
import 'package:leftover_mobile/widgets/top_snack_bar.dart';

class ReviewSection extends StatefulWidget {
  final int recipeId;
  final String? authToken;
  final Future<void> Function()? onAuthenticated;

  const ReviewSection({
    super.key,
    required this.recipeId,
    this.onAuthenticated,
    this.authToken,
  });

  @override
  State<ReviewSection> createState() => _ReviewSectionState();
}

class _ReviewSectionState extends State<ReviewSection> {
  final ApiClient _api = ApiClient();
  int? _currentUserId;
  bool _mutating = false;
  List<Review> _reviews = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchReviews();
  }

  @override
  void didUpdateWidget(covariant ReviewSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authToken != widget.authToken && !_mutating) {
      _fetchReviews();
    }
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _fetchReviews() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final token = await AuthStorage.getToken();
      final userId = token == null || token.isEmpty
          ? null
          : await AuthStorage.getUserId();
      final response = await _api.get(
        reviewsPath,
        queryParameters: {'recipe': widget.recipeId.toString()},
      );
      if (response is! List) {
        throw const FormatException();
      }
      final reviews = response
          .map((item) => Review.fromJson(item as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _currentUserId = userId;
        _reviews = reviews;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Failed to load reviews. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _notify(String message, {bool success = false}) {
    if (!mounted) return;
    showTopSnackBar(
      context,
      SnackBar(
        content: Text(message),
        backgroundColor: success
            ? const Color(0xFF264736)
            : const Color(0xFF7A1A0F),
      ),
    );
  }

  String _failure(Object error) {
    if (error is ApiException) {
      switch (error.statusCode) {
        case 401:
          return 'Your session is invalid. Please log in again from Profile.';
        case 403:
          return 'You do not have permission to change this review.';
        case 404:
          return 'This review or recipe is no longer available.';
        case 400:
          if (error.message.contains('already reviewed')) {
            return 'You have already reviewed this recipe.';
          }
          return 'Invalid review. Please check your input.';
        case 502:
          return 'Failed to upload photos. Please try again.';
        case 408:
          return 'Connection timed out. Refresh reviews before trying again.';
        case 0:
          return 'Unable to connect to the server.';
      }
    }
    return 'Unable to complete the request. Please try again.';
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
                  errorBuilder: (_, _, _) => const Padding(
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
    if (_mutating || _isLoading) return;
    if (_currentUserId == null) {
      setState(() => _mutating = true);
      try {
        final loggedIn = await openLoginForResult(context);
        if (!mounted || !loggedIn) return;
        await widget.onAuthenticated?.call();
        if (!mounted) return;
        await _fetchReviews();
        if (!mounted || _currentUserId == null || _error != null) return;
      } finally {
        if (mounted) setState(() => _mutating = false);
      }
      if (!mounted || _currentUserId == null || _error != null) return;
    }
    if (existingReview != null && existingReview.user != _currentUserId) {
      return;
    }
    if (existingReview == null &&
        _reviews.any((r) => r.user == _currentUserId)) {
      _notify('You have already reviewed this recipe.');
      return;
    }
    setState(() => _mutating = true);
    try {
      final saved = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ReviewFormDialog(
          existingReview: existingReview,
          failure: _failure,
          onDelete: (image) async {
            await _api.delete(
              '${reviewDetailPath(existingReview!.id)}images/${image.id}/',
              authenticated: true,
            );
          },
          onSave: (rating, comment, files) async {
            await _api.multipart(
              existingReview == null ? 'POST' : 'PATCH',
              existingReview == null
                  ? reviewsPath
                  : reviewDetailPath(existingReview.id),
              fields: {
                'rating': rating.toString(),
                'comment': comment,
                if (existingReview == null)
                  'recipe': widget.recipeId.toString(),
              },
              files: files
                  .map(
                    (photo) => http.MultipartFile.fromBytes(
                      'images',
                      photo.bytes,
                      filename: photo.name,
                      contentType: MediaType.parse(photo.mime),
                    ),
                  )
                  .toList(),
              authenticated: true,
            );
          },
        ),
      );
      if (!mounted) return;
      if (saved != true) {
        await _fetchReviews();
        return;
      }
      _notify(
        existingReview == null
            ? 'Review submitted successfully!'
            : 'Review updated successfully!',
        success: true,
      );
      await _fetchReviews();
    } catch (e) {
      if (!mounted) return;
      _notify(_failure(e));
      await _fetchReviews();
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  Future<void> _confirmDeleteReview(Review review) async {
    if (_mutating || _isLoading || review.user != _currentUserId) return;
    setState(() => _mutating = true);
    try {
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
      if (!mounted || confirmed != true) return;
      await _api.delete(reviewDetailPath(review.id), authenticated: true);
      if (!mounted) return;
      _notify('Review deleted successfully.', success: true);
      await _fetchReviews();
    } catch (e) {
      if (!mounted) return;
      _notify(_failure(e));
      await _fetchReviews();
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasReviewed =
        _currentUserId != null && _reviews.any((r) => r.user == _currentUserId);

    final avgRating = _reviews.isEmpty
        ? 0.0
        : _reviews.map((r) => r.rating).reduce((a, b) => a + b) /
              _reviews.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 36),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Reviews & Ratings', style: AppTextStyles.sectionTitle),
                if (_reviews.isNotEmpty)
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '${avgRating.toStringAsFixed(2)} (${_reviews.length} ${_reviews.length == 1 ? 'review' : 'reviews'})',
                        style: const TextStyle(color: Color(0xFF71655F)),
                      ),
                    ],
                  ),
              ],
            ),
            if (!hasReviewed)
              ElevatedButton.icon(
                onPressed: _mutating || _isLoading || _error != null
                    ? null
                    : () => _showReviewFormDialog(),
                icon: const Icon(Icons.rate_review, size: 18),
                label: const Text('Write a Review'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.content),
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else if (_error != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_error!, style: const TextStyle(color: Colors.red)),
              TextButton(
                onPressed: _fetchReviews,
                child: const Text('Try Again'),
              ),
            ],
          )
        else if (_reviews.isEmpty)
          const Text(
            'No reviews yet. Be the first to review this recipe!',
            style: TextStyle(color: Color(0xFF71655F)),
          )
        else
          ..._reviews.map((review) {
            final isOwner =
                _currentUserId != null && review.user == _currentUserId;

            return Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.item),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.content),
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
                            enabled: !_mutating && !_isLoading,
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
                                    Icon(
                                      Icons.delete,
                                      size: 18,
                                      color: Colors.red,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Delete',
                                      style: TextStyle(color: Colors.red),
                                    ),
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
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            final imgUrl = review.images[idx].image;
                            final fullUrl = Uri.parse('$apiBaseUrl/')
                                .resolve(imgUrl)
                                .toString();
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

class _SelectedPhoto {
  final Uint8List bytes;
  final String name;
  final String mime;
  const _SelectedPhoto(this.bytes, this.name, this.mime);
}

class _ReviewFormDialog extends StatefulWidget {
  const _ReviewFormDialog({
    this.existingReview,
    required this.onSave,
    required this.onDelete,
    required this.failure,
  });
  final Review? existingReview;
  final Future<void> Function(int, String, List<_SelectedPhoto>) onSave;
  final Future<void> Function(ReviewImage) onDelete;
  final String Function(Object) failure;

  @override
  State<_ReviewFormDialog> createState() => _ReviewFormDialogState();
}

class _ReviewFormDialogState extends State<_ReviewFormDialog> {
  late int _rating;
  late final TextEditingController _comment;
  late final List<ReviewImage> _existing;
  final List<_SelectedPhoto> _photos = [];
  bool _busy = false;
  String? _error;
  int get _count => _existing.length + _photos.length;

  @override
  void initState() {
    super.initState();
    _rating = widget.existingReview?.rating ?? 0;
    _comment = TextEditingController(
      text: widget.existingReview?.comment ?? '',
    );
    _existing = [...?widget.existingReview?.images];
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_busy || _count >= 3) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final files = await ImagePicker().pickMultiImage();
      if (!mounted) return;
      if (files.length > 3 - _count) {
        setState(() => _error = 'You can upload up to 3 photos.');
        return;
      }
      final selected = <_SelectedPhoto>[];
      for (final file in files) {
        if (await file.length() > 2 * 1024 * 1024) {
          throw const FormatException('Each photo must not exceed 2 MB.');
        }
        final bytes = await file.readAsBytes();
        if (bytes.length > 2 * 1024 * 1024) {
          throw const FormatException('Each photo must not exceed 2 MB.');
        }
        final ext = file.name.toLowerCase().split('.').last;
        final mime = switch (ext) {
          'jpg' || 'jpeg' => 'image/jpeg',
          'png' => 'image/png',
          'webp' => 'image/webp',
          _ => null,
        };
        if (mime == null) {
          throw const FormatException('Only JPG, PNG, and WebP are supported.');
        }
        selected.add(_SelectedPhoto(bytes, file.name, mime));
      }
      if (mounted) setState(() => _photos.addAll(selected));
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to select photos. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removeExisting(ReviewImage image) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Photo'),
        content: const Text(
          'This photo will be deleted immediately, even if you cancel editing.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onDelete(image);
      if (mounted) setState(() => _existing.remove(image));
    } catch (e) {
      if (mounted) setState(() => _error = widget.failure(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy || _rating == 0) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(_rating, _comment.text.trim(), _photos);
      if (!mounted) return;
      setState(() => _busy = false);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = widget.failure(e);
          _busy = false;
        });
      }
    }
  }

  void _previewPhoto(ImageProvider image) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black87,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(
                child: Image(
                  image: image,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Padding(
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
              tooltip: 'Close Preview',
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              onPressed: () => Navigator.pop(dialogContext),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumbnail(ImageProvider image, VoidCallback remove) {
    return SizedBox(
      width: 88,
      child: Column(
        children: [
          Tooltip(
            message: 'View Photo',
            child: GestureDetector(
              onTap: _busy ? null : () => _previewPhoto(image),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image(
                  image: image,
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox(
                    width: 80,
                    height: 80,
                    child: Icon(Icons.broken_image_outlined),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Remove Photo',
            onPressed: _busy ? null : remove,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingReview != null;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(isEdit ? 'Edit Review' : 'Write a Review'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                children: List.generate(5, (index) {
                  final star = index + 1;
                  return IconButton(
                    icon: Icon(
                      star <= _rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 32,
                    ),
                    onPressed: _busy
                        ? null
                        : () => setState(() => _rating = star),
                  );
                }),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _comment,
                enabled: !_busy,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Share your cooking experience...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Photos (Optional) — $_count/3'),
              const Text('JPG, PNG or WebP. Max 2 MB each.'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                children: [
                  for (final image in _existing)
                    _thumbnail(
                      NetworkImage(
                        Uri.parse('$apiBaseUrl/')
                            .resolve(image.image)
                            .toString(),
                      ),
                      () => _removeExisting(image),
                    ),
                  for (final photo in _photos)
                    _thumbnail(
                      MemoryImage(photo.bytes),
                      () => setState(() => _photos.remove(photo)),
                    ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: _busy || _count >= 3 ? null : _pick,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Add Photos'),
              ),
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _busy || _rating == 0 ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF335F49),
              foregroundColor: Colors.white,
            ),
            child: Text(
              _busy
                  ? 'Please wait...'
                  : isEdit
                  ? 'Save'
                  : 'Submit',
            ),
          ),
        ],
      ),
    );
  }
}
