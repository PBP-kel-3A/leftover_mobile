import 'package:flutter/material.dart';
import 'package:leftover_mobile/models/pantry_item.dart';
import 'package:leftover_mobile/theme/app_design.dart';

// Warna dari static/css/pantry.css (versi web)
const _deepRed = AppColors.tomato;
const _panel = AppColors.cream;
const _inputBorder = AppColors.border;
const _sage = AppColors.leaf;
const _ink = AppColors.ink;
const _labelColor = AppColors.ink;
const _placeholder = AppColors.muted;
const _bodyText = AppColors.muted;

/// Sama dengan batas DecimalField di Django: max_digits=8, decimal_places=2.
String? validatePantryQuantity(String? value) {
  final text = (value ?? '').trim().replaceAll(',', '.');
  if (text.isEmpty) return 'Quantity is required.';
  final match = RegExp(r'^(\d+)(?:\.(\d+))?$').firstMatch(text);
  if (match == null) return 'Enter a valid number.';
  if ((match.group(2)?.length ?? 0) > 2) return 'Max 2 decimal places.';
  final whole = match.group(1)!.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  if (whole.length > 6) return 'Max 999999.99.';
  if (double.parse(text) < 0.01) return 'Must be greater than 0.';
  return null;
}

/// Saran nama bahan yang cocok dengan [query], seperti <datalist> di web:
/// yang diawali [query] dulu, lalu yang mengandung [query]. Tidak ada saran
/// kalau [query] kosong, atau kalau satu-satunya yang cocok adalah nama yang
/// sudah persis diketik/dipilih (supaya daftar tertutup setelah memilih).
List<String> matchIngredientNames(
  List<String> names,
  String query, {
  int limit = 30,
}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  final startsWith = <String>[];
  final contains = <String>[];
  for (final name in names) {
    final lower = name.toLowerCase();
    if (lower.startsWith(q)) {
      startsWith.add(name);
    } else if (lower.contains(q)) {
      contains.add(name);
    }
  }
  final matches = [...startsWith, ...contains];
  if (matches.length == 1 && matches.single.toLowerCase() == q) {
    return const [];
  }
  return matches.take(limit).toList();
}

/// Bottom sheet untuk menambah ([item] null) atau mengedit bahan.
/// Mengembalikan [PantryItemInput] kalau disimpan, null kalau dibatalkan.
///
/// [ingredientNames] (opsional) dipakai untuk saran di kolom nama bahan.
Future<PantryItemInput?> showPantryFormSheet(
  BuildContext context, {
  PantryItem? item,
  Future<List<String>>? ingredientNames,
}) {
  return showModalBottomSheet<PantryItemInput>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: _panel,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) =>
        _PantryFormSheet(item: item, ingredientNames: ingredientNames),
  );
}

class _PantryFormSheet extends StatefulWidget {
  const _PantryFormSheet({this.item, this.ingredientNames});

  final PantryItem? item;
  final Future<List<String>>? ingredientNames;

  @override
  State<_PantryFormSheet> createState() => _PantryFormSheetState();
}

class _PantryFormSheetState extends State<_PantryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final FocusNode _nameFocus = FocusNode();
  List<String> _ingredientNames = const [];
  late final TextEditingController _quantityController;
  late final TextEditingController _recipeNameController;
  late String _category;
  late String _unit;
  late String _storage;
  DateTime? _expiryDate;
  bool _submitted = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.name ?? '');
    _quantityController = TextEditingController(
      text: item?.quantityDisplay ?? '',
    );
    _recipeNameController = TextEditingController(text: item?.recipeName ?? '');
    _category = item?.category ?? 'other';
    _unit = item?.unit ?? 'pcs';
    _storage = item?.storage ?? 'chiller';
    _expiryDate = item?.expiryDate;
    widget.ingredientNames?.then((names) {
      if (mounted) setState(() => _ingredientNames = names);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocus.dispose();
    _quantityController.dispose();
    _recipeNameController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    // Rentang dibuat lebar: kalau tanggal bahan yang diedit berada di luar
    // firstDate..lastDate, showDatePicker akan error (assert).
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? today,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _expiryDate = picked);
  }

  void _submit() {
    // Setelah percobaan pertama, error ikut hilang begitu field diperbaiki
    setState(() => _submitted = true);
    final valid = _formKey.currentState!.validate();
    if (!valid || _expiryDate == null) return;

    Navigator.pop(
      context,
      PantryItemInput(
        name: _nameController.text.trim(),
        category: _category,
        quantity: _quantityController.text.trim().replaceAll(',', '.'),
        unit: _unit,
        storage: _storage,
        expiryDate: _expiryDate!,
        recipeName: _recipeNameController.text.trim(),
      ),
    );
  }

  /// Kolom nama bahan + daftar saran di bawahnya saat mengetik.
  Widget _buildNameField() {
    return LayoutBuilder(
      builder: (context, constraints) => RawAutocomplete<String>(
        textEditingController: _nameController,
        focusNode: _nameFocus,
        optionsBuilder: (value) =>
            matchIngredientNames(_ingredientNames, value.text),
        fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
            TextFormField(
              controller: controller,
              focusNode: focusNode,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              decoration: _decoration(hint: 'e.g. Eggs, Carrots...'),
              onFieldSubmitted: (_) => onSubmitted(),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Ingredient name is required.'
                  : null,
            ),
        optionsViewBuilder: (context, onSelected, options) =>
            _IngredientSuggestions(
              width: constraints.maxWidth,
              query: _nameController.text.trim(),
              options: options.toList(),
              onSelected: onSelected,
            ),
      ),
    );
  }

  /// Gaya .pantry-input: kotak putih, garis krem, placeholder abu-abu.
  InputDecoration _decoration({String? hint, String? errorText}) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _placeholder),
      errorText: errorText,
      counterText: '',
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.content,
        vertical: 14,
      ),
      border: border(_inputBorder),
      enabledBorder: border(_inputBorder),
      focusedBorder: border(_sage, 2),
      errorBorder: border(_deepRed),
      focusedErrorBorder: border(_deepRed, 2),
    );
  }

  Widget _dropdown(
    String value,
    Map<String, String> options,
    ValueChanged<String> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF5A4F47)),
      dropdownColor: Colors.white,
      style: const TextStyle(color: _ink, fontSize: 15),
      decoration: _decoration(),
      items: options.entries
          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: (v) => onChanged(v!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateText = _expiryDate == null
        ? null
        : MaterialLocalizations.of(context).formatMediumDate(_expiryDate!);

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.page,
        right: AppSpacing.page,
        top: AppSpacing.item,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.page,
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: _submitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.content),
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _deepRed,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _isEdit ? Icons.edit_outlined : Icons.edit_note,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _isEdit ? 'Edit Ingredient' : 'Log New Ingredient',
                    style: AppTextStyles.sectionTitle.copyWith(color: _ink),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _isEdit
                    ? 'Update the details of this ingredient.'
                    : 'Just restocked? Log it now so its shelf life is '
                          'tracked automatically.',
                style: const TextStyle(
                  color: _bodyText,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.page),
              _LabeledField(
                label: 'Ingredient Name',
                required: true,
                child: _buildNameField(),
              ),
              _LabeledField(
                label: 'Category',
                child: _dropdown(
                  _category,
                  PantryChoices.categories,
                  (v) => setState(() => _category = v),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _LabeledField(
                      label: 'Quantity',
                      child: TextFormField(
                        controller: _quantityController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: _decoration(hint: '0'),
                        validator: validatePantryQuantity,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _LabeledField(
                      label: 'Unit',
                      child: _dropdown(
                        _unit,
                        PantryChoices.units,
                        (v) => setState(() => _unit = v),
                      ),
                    ),
                  ),
                ],
              ),
              _LabeledField(
                label: 'Storage Location',
                child: Row(
                  children: [
                    for (final (value, label, icon) in const [
                      ('chiller', 'Fridge (Chiller)', Icons.kitchen_outlined),
                      ('freezer', 'Freezer', Icons.ac_unit),
                      ('pantry', 'Room Temp / Shelf', Icons.thermostat),
                    ]) ...[
                      if (value != 'chiller') const SizedBox(width: 8),
                      Expanded(
                        child: _StorageTile(
                          label: label,
                          icon: icon,
                          selected: _storage == value,
                          onTap: () => setState(() => _storage = value),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              _LabeledField(
                label: 'Estimated Expiry Date',
                child: InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(10),
                  child: InputDecorator(
                    isEmpty: dateText == null,
                    decoration:
                        _decoration(
                          hint: 'dd/mm/yyyy',
                          errorText: _expiryDate == null && _submitted
                              ? 'Expiry date is required.'
                              : null,
                        ).copyWith(
                          suffixIcon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                            color: _ink,
                          ),
                        ),
                    child: Text(
                      dateText ?? '',
                      style: const TextStyle(color: _ink, fontSize: 15),
                    ),
                  ),
                ),
              ),
              if (_isEdit)
                _LabeledField(
                  label: 'Recipe Catalog Name (optional)',
                  helper:
                      'Used by "Find recipes" when the name above is not '
                      'in the catalog.',
                  child: TextFormField(
                    controller: _recipeNameController,
                    maxLength: 100,
                    decoration: _decoration(hint: 'e.g. eggs, chicken breast'),
                  ),
                ),
              const SizedBox(height: 4),
              FilledButton.icon(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: _deepRed,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(_isEdit ? 'Save Changes' : 'Save to Pantry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Label tebal di atas field (bukan di dalam), seperti .pantry-field di web.
class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.child,
    this.required = false,
    this.helper,
  });

  final String label;
  final Widget child;
  final bool required;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _labelColor,
                  ),
                ),
              ),
              if (required)
                const Text(
                  '*Required',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _deepRed,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          child,
          if (helper != null) ...[
            const SizedBox(height: 6),
            Text(
              helper!,
              style: const TextStyle(fontSize: 12, color: _bodyText),
            ),
          ],
        ],
      ),
    );
  }
}

/// Satu pilihan lokasi simpan; terpilih = merah tua, seperti di web.
class _StorageTile extends StatelessWidget {
  const _StorageTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : _ink;
    return Material(
      color: selected ? _deepRed : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: selected ? _deepRed : _inputBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 72,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak saran nama bahan (muncul di bawah kolom nama saat mengetik).
class _IngredientSuggestions extends StatelessWidget {
  const _IngredientSuggestions({
    required this.width,
    required this.query,
    required this.options,
    required this.onSelected,
  });

  final double width;
  final String query;
  final List<String> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final highlighted = AutocompleteHighlightedOption.of(context);
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Material(
          color: Colors.white,
          elevation: 6,
          shadowColor: const Color(0x33000000),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: _inputBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: 240, maxWidth: width),
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 6),
              shrinkWrap: true,
              itemCount: options.length,
              itemBuilder: (context, index) {
                final name = options[index];
                return InkWell(
                  onTap: () => onSelected(name),
                  child: Container(
                    color: index == highlighted
                        ? _panel.withValues(alpha: 0.6)
                        : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: _highlightMatch(name),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Bagian nama yang cocok dengan ketikan user dibuat tebal.
  Widget _highlightMatch(String name) {
    const base = TextStyle(color: _ink, fontSize: 14);
    final start = name.toLowerCase().indexOf(query.toLowerCase());
    if (query.isEmpty || start < 0) return Text(name, style: base);
    final end = start + query.length;
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: name.substring(0, start)),
          TextSpan(
            text: name.substring(start, end),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: _deepRed,
            ),
          ),
          TextSpan(text: name.substring(end)),
        ],
      ),
    );
  }
}
