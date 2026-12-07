import 'package:flutter/material.dart';
import 'package:leftover_mobile/widgets/shopping/shopping_colors.dart';

/// Form tambah barang: nama bahan + jumlah/catatan.
///
/// [onSubmit] mengembalikan `true` kalau barang berhasil disimpan,
/// supaya isian form dikosongkan.
class ShoppingAddForm extends StatefulWidget {
  const ShoppingAddForm({
    super.key,
    required this.onSubmit,
    this.isSubmitting = false,
  });

  final Future<bool> Function(String name, String quantity) onSubmit;
  final bool isSubmitting;

  @override
  State<ShoppingAddForm> createState() => _ShoppingAddFormState();
}

class _ShoppingAddFormState extends State<ShoppingAddForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _nameFocus = FocusNode();

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.isSubmitting || !_formKey.currentState!.validate()) return;

    final saved = await widget.onSubmit(
      _nameController.text.trim(),
      _quantityController.text.trim(),
    );
    if (saved && mounted) {
      _nameController.clear();
      _quantityController.clear();
      _formKey.currentState!.reset();
      _nameFocus.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ShoppingColors.beige,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              key: const Key('shopping-name-field'),
              controller: _nameController,
              focusNode: _nameFocus,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: _decoration('Bahan yang ingin dibeli (cth: tempe)'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Nama bahan wajib diisi'
                  : null,
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('shopping-quantity-field'),
                    controller: _quantityController,
                    maxLength: 50,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: _decoration('Jumlah (cth: 1 pcs)'),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    key: const Key('shopping-add-button'),
                    onPressed: widget.isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ShoppingColors.greenDark,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: ShoppingColors.greenDark
                          .withValues(alpha: 0.6),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: widget.isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.add_shopping_cart, size: 20),
                    label: const Text(
                      'Tambah',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _decoration(String hint) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: ShoppingColors.muted, fontSize: 14),
      counterText: '',
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: ShoppingColors.green, width: 1.5),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: ShoppingColors.danger),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: ShoppingColors.danger, width: 1.5),
      ),
    );
  }
}
