/// Barang di daftar belanja, sesuai JSON dari `/api/shopping/`.
class ShoppingItem {
  final int id;
  final String name;

  /// Jumlah atau catatan bebas, misalnya "1 botol" atau "yang pedas".
  final String quantity;
  final bool isPurchased;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ShoppingItem({
    required this.id,
    required this.name,
    this.quantity = '',
    this.isPurchased = false,
    this.createdAt,
    this.updatedAt,
  });

  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    return ShoppingItem(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      quantity: json['quantity'] as String? ?? '',
      isPurchased: json['is_purchased'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
    );
  }

  ShoppingItem copyWith({bool? isPurchased}) {
    return ShoppingItem(
      id: id,
      name: name,
      quantity: quantity,
      isPurchased: isPurchased ?? this.isPurchased,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

/// Hasil `POST /api/shopping/`.
///
/// Server menganggap "tahu", "Tahu", dan "TAHU" barang yang sama. Kalau
/// barang itu sudah ada di daftar (belum dibeli), jumlahnya ditambah dan
/// [merged] bernilai `true`; [item] adalah barang lama dengan jumlah baru.
class ShoppingAddResult {
  final ShoppingItem item;
  final bool merged;

  const ShoppingAddResult({required this.item, required this.merged});

  factory ShoppingAddResult.fromJson(Map<String, dynamic> json) {
    return ShoppingAddResult(
      item: ShoppingItem.fromJson(json['item'] as Map<String, dynamic>),
      merged: json['merged'] as bool? ?? false,
    );
  }
}
