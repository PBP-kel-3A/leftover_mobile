/// Pilihan nilai yang sama dengan TextChoices di pantry/models.py (Django).
class PantryChoices {
  static const Map<String, String> categories = {
    'vegetables': 'Vegetables',
    'protein': 'Protein',
    'fruits': 'Fruits',
    'spices': 'Spices & Seasonings',
    'carbs': 'Carbohydrates',
    'other': 'Other',
  };

  static const Map<String, String> units = {
    'pcs': 'pcs',
    'g': 'g',
    'kg': 'kg',
    'ml': 'ml',
    'l': 'L',
    'clove': 'clove',
    'stalk': 'stalk',
    'bunch': 'bunch',
    'slice': 'slice',
    'pack': 'pack',
  };

  static const Map<String, String> storages = {
    'chiller': 'Fridge (Chiller)',
    'freezer': 'Freezer',
    'pantry': 'Room Temp / Shelf',
  };

  /// Pilihan "Sort by", sama dengan SORT_OPTIONS di pantry/views.py.
  static const Map<String, String> sorts = {
    'expiry': 'Nearest Expiry',
    'expiry_desc': 'Furthest Expiry',
    'name': 'Name (A-Z)',
    'recent': 'Recently Added',
  };

  /// Chip filter di halaman web tidak memuat "Other".
  static Map<String, String> get categoryChips => {
    for (final e in categories.entries)
      if (e.key != 'other') e.key: e.value,
  };
}

/// Satu bahan di pantry milik user, sesuai PantryItemSerializer.
class PantryItem {
  const PantryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.storage,
    required this.expiryDate,
    required this.recipeName,
    required this.quantityDisplay,
    required this.unitDisplay,
    required this.daysLeft,
    required this.statusTone,
    required this.isExpired,
    required this.statusLabel,
    this.createdAt,
  });

  final int id;
  final String name;
  final String category;
  final double quantity;
  final String unit;
  final String storage;
  final DateTime expiryDate;
  final String recipeName;
  final String quantityDisplay;
  final String unitDisplay;
  final int daysLeft;

  /// safe (hijau), soon (pink), atau expired (hitam).
  final String statusTone;
  final bool isExpired;
  final String statusLabel;
  final DateTime? createdAt;

  String get categoryLabel => PantryChoices.categories[category] ?? category;
  String get storageLabel => PantryChoices.storages[storage] ?? storage;

  factory PantryItem.fromJson(Map<String, dynamic> json) {
    return PantryItem(
      id: json['id'] as int,
      name: json['name'] as String,
      category: (json['category'] as String?) ?? 'other',
      quantity: double.tryParse(json['quantity'].toString()) ?? 0,
      unit: json['unit'] as String,
      storage: json['storage'] as String,
      expiryDate: DateTime.parse(json['expiry_date'] as String),
      recipeName: (json['recipe_name'] as String?) ?? '',
      quantityDisplay: json['quantity_display'].toString(),
      unitDisplay: json['unit_display'].toString(),
      daysLeft: json['days_left'] as int,
      statusTone: json['status_tone'] as String,
      isExpired: json['is_expired'] as bool,
      statusLabel: json['status_label'] as String,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String)?.toLocal(),
    );
  }
}

/// Data yang dikirim saat menambah atau mengedit bahan.
class PantryItemInput {
  const PantryItemInput({
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.storage,
    required this.expiryDate,
    this.recipeName = '',
  });

  final String name;
  final String category;
  final String quantity;
  final String unit;
  final String storage;
  final DateTime expiryDate;
  final String recipeName;

  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category,
    'quantity': quantity,
    'unit': unit,
    'storage': storage,
    'expiry_date': formatApiDate(expiryDate),
    'recipe_name': recipeName,
  };
}

class PantrySummary {
  const PantrySummary({
    required this.totalItems,
    required this.expiringSoonCount,
  });

  final int totalItems;
  final int expiringSoonCount;

  factory PantrySummary.fromJson(Map<String, dynamic> json) => PantrySummary(
    totalItems: json['total_items'] as int,
    expiringSoonCount: json['expiring_soon_count'] as int,
  );
}

/// Hasil /api/pantry/find-recipes/: kata kunci untuk katalog resep.
class PantryRecipeKeywords {
  const PantryRecipeKeywords({
    required this.keywords,
    required this.skipped,
    required this.catalogEmpty,
  });

  final List<String> keywords;
  final List<String> skipped;
  final bool catalogEmpty;

  factory PantryRecipeKeywords.fromJson(Map<String, dynamic> json) =>
      PantryRecipeKeywords(
        keywords: List<String>.from(json['keywords'] as List),
        skipped: List<String>.from(json['skipped'] as List),
        catalogEmpty: json['catalog_empty'] as bool,
      );
}

/// 05-12-2026, format tanggal di tabel web (d-m-Y).
String formatDisplayDate(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$d-$m-${date.year}';
}

/// 2026-12-05 (format DateField Django).
String formatApiDate(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}
