import 'package:flutter/material.dart';
import 'package:leftover_mobile/widgets/shopping/shopping_colors.dart';

/// Hero hijau di atas halaman: judul, deskripsi, dan tombol
/// "Pindahkan tercoret ke stok dapur".
class ShoppingHeader extends StatelessWidget {
  const ShoppingHeader({
    super.key,
    this.purchasedCount = 0,
    this.isTransferring = false,
    this.onTransfer,
    this.showTransferButton = true,
  });

  final int purchasedCount;
  final bool isTransferring;

  /// `null` membuat tombol nonaktif.
  final VoidCallback? onTransfer;
  final bool showTransferButton;

  @override
  Widget build(BuildContext context) {
    final enabled = onTransfer != null && !isTransferring;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            Color(0xFFFFFDF7),
            Color(0xFFBCD0BF),
            ShoppingColors.greenSoft,
            ShoppingColors.greenDark,
          ],
          stops: [0, 0.35, 0.7, 1],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Shopping List',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: ShoppingColors.title,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Shop smart, not hungry. List what you are missing, cross off '
                'what you have bought, then move it to your kitchen stock.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: ShoppingColors.ink,
                ),
              ),
              if (showTransferButton) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: enabled ? onTransfer : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ShoppingColors.maroon,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: ShoppingColors.maroon.withValues(
                        alpha: 0.45,
                      ),
                      disabledForegroundColor: Colors.white70,
                      elevation: 3,
                      shape: const StadiumBorder(),
                    ),
                    icon: isTransferring
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.sync, size: 18),
                    label: Text(
                      purchasedCount > 0
                          ? 'Move crossed-out items to kitchen stock ($purchasedCount)'
                          : 'Move crossed-out items to kitchen stock',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
