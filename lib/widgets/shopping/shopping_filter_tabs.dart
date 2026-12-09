import 'package:flutter/material.dart';
import 'package:leftover_mobile/widgets/shopping/shopping_colors.dart';

enum ShoppingFilter { all, pending, purchased }

/// Tab filter "Semua Barang", "Belum Dibeli", "Sudah Dibeli" beserta jumlahnya.
class ShoppingFilterTabs extends StatelessWidget {
  const ShoppingFilterTabs({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.allCount,
    required this.pendingCount,
    required this.purchasedCount,
  });

  final ShoppingFilter selected;
  final ValueChanged<ShoppingFilter> onChanged;
  final int allCount;
  final int pendingCount;
  final int purchasedCount;

  @override
  Widget build(BuildContext context) {
    final tabs = {
      ShoppingFilter.all: 'All Items ($allCount)',
      ShoppingFilter.pending: 'Not Purchased ($pendingCount)',
      ShoppingFilter.purchased: 'Purchased ($purchasedCount)',
    };

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: ShoppingColors.maroon,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final entry in tabs.entries) ...[
            if (entry.key != ShoppingFilter.all) const SizedBox(width: 6),
            Expanded(
              child: _TabButton(
                label: entry.value,
                isSelected: entry.key == selected,
                onTap: () => onChanged(entry.key),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? ShoppingColors.maroonDark : Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 40,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : ShoppingColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
