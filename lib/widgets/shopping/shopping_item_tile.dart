import 'package:flutter/material.dart';
import 'package:leftover_mobile/models/shopping_item.dart';
import 'package:leftover_mobile/widgets/shopping/shopping_colors.dart';

/// Satu baris barang: checkbox "Sudah Dibeli", nama (jumlah), dan tombol hapus.
/// Barang yang sudah dibeli langsung dicoret.
class ShoppingItemTile extends StatelessWidget {
  const ShoppingItemTile({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onDelete,
    this.isBusy = false,
  });

  final ShoppingItem item;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  /// Sedang dihapus: tombol hapus dinonaktifkan.
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final purchased = item.isPurchased;
    final decoration = purchased ? TextDecoration.lineThrough : null;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: purchased ? 0.7 : 1,
      child: Material(
        color: ShoppingColors.cream,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
            child: Row(
              children: [
                Checkbox(
                  value: purchased,
                  onChanged: (_) => onToggle(),
                  activeColor: ShoppingColors.green,
                  side: const BorderSide(color: Color(0xFFCFC8BF), width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  semanticLabel: 'Tandai ${item.name} sudah dibeli',
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: item.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: ShoppingColors.ink,
                          ),
                        ),
                        if (item.quantity.isNotEmpty)
                          TextSpan(
                            text: '  (${item.quantity})',
                            style: const TextStyle(color: ShoppingColors.muted),
                          ),
                      ],
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      decoration: decoration,
                      decorationColor: ShoppingColors.muted,
                      decorationThickness: 2,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus ${item.name}',
                  onPressed: isBusy ? null : onDelete,
                  icon: const Icon(Icons.close),
                  color: ShoppingColors.ink,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
