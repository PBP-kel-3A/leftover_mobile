import 'dart:async';

import 'package:flutter/material.dart';
import 'package:leftover_mobile/models/pantry_item.dart';
import 'package:leftover_mobile/screens/login_page.dart';
import 'package:leftover_mobile/screens/pantry/pantry_form_sheet.dart';
import 'package:leftover_mobile/screens/pantry/pantry_recipe_results_page.dart';
import 'package:leftover_mobile/services/pantry/pantry_service.dart';
import 'package:leftover_mobile/theme/app_design.dart';

/// Versi Flutter dari halaman pantry/pantry_list.html (Django).
class PantryTrackerPage extends StatefulWidget {
  const PantryTrackerPage({super.key});

  @override
  State<PantryTrackerPage> createState() => _PantryTrackerPageState();
}

class _PantryTrackerPageState extends State<PantryTrackerPage> {
  late final PantryService _service;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  bool _checkingLogin = true;
  bool _loggedIn = false;
  bool _isLoading = false;
  String? _error;

  List<PantryItem> _items = [];
  PantrySummary? _summary;
  String _category = '';
  String _sort = 'expiry';
  final Set<int> _selectedIds = {};
  // Bahan yang sedang diedit/dihapus, supaya aksinya tidak terkirim dua kali
  final Set<int> _busyIds = {};
  bool _findingRecipes = false;
  // Nomor permintaan terakhir; hasil permintaan lama (mis. saat mengetik
  // cepat di kolom pencarian) diabaikan kalau datang belakangan.
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _service = PantryService();
    _checkLogin();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkLogin() async {
    final loggedIn = await _service.hasToken(); // token dari AuthStorage
    if (!mounted) return;
    setState(() {
      _loggedIn = loggedIn;
      _checkingLogin = false;
    });
    if (_loggedIn) _loadAll();
  }

  Future<void> _loadAll() async {
    if (!mounted || !_loggedIn) return;
    final token = ++_loadToken;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _service.getItems(
          search: _searchController.text,
          category: _category,
          sort: _sort,
        ),
        _service.getSummary(),
      ]);
      if (!mounted || token != _loadToken) return;
      setState(() {
        _items = results[0] as List<PantryItem>;
        _summary = results[1] as PantrySummary;
        // Buang centang untuk bahan yang sudah tidak ada
        final ids = _items.map((e) => e.id).toSet();
        _selectedIds.removeWhere((id) => !ids.contains(id));
      });
    } catch (e) {
      if (!mounted || token != _loadToken) return;
      if (_isSessionExpired(e)) return;
      setState(
        () => _error = e is PantryException
            ? e.message
            : 'Failed to load pantry: $e',
      );
    } finally {
      if (mounted && token == _loadToken) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Sesi habis -> tampilkan lagi ajakan login, bukan pesan error biasa.
  bool _isSessionExpired(Object error) {
    if (error is! PantryException || !error.isAuthError) return false;
    if (mounted) {
      setState(() {
        _loggedIn = false;
        _items = [];
        _summary = null;
        _selectedIds.clear();
      });
    }
    return true;
  }

  /// Snackbar error untuk aksi tambah/edit/hapus/cari resep.
  void _showActionError(Object error) {
    if (!mounted) return;
    if (_isSessionExpired(error)) {
      _showSnack('Your session has ended. Please log in again.', isError: true);
      return;
    }
    _showSnack(error.toString(), isError: true);
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), _loadAll);
  }

  void _showSnack(String message, {bool isError = false}) {
    // Halaman bisa sudah ditutup (pindah tab) saat permintaan selesai
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? PantryColors.deepRed
              : PantryColors.darkGreen,
        ),
      );
  }

  Future<void> _addItem() async {
    final input = await showPantryFormSheet(
      context,
      ingredientNames: _service.getIngredientNames(),
    );
    if (input == null) return;
    try {
      final item = await _service.createItem(input);
      _showSnack('${item.name} was added to your pantry.');
      _loadAll();
    } catch (e) {
      _showActionError(e);
    }
  }

  Future<void> _editItem(PantryItem item) async {
    if (_busyIds.contains(item.id)) return;
    final input = await showPantryFormSheet(
      context,
      item: item,
      ingredientNames: _service.getIngredientNames(),
    );
    if (input == null || !mounted) return;
    setState(() => _busyIds.add(item.id));
    try {
      final updated = await _service.updateItem(item.id, input);
      _showSnack('${updated.name} was updated.');
    } catch (e) {
      _showActionError(e);
    } finally {
      if (mounted) setState(() => _busyIds.remove(item.id));
    }
    // Muat ulang juga saat gagal: bahan mungkin sudah dihapus di web
    _loadAll();
  }

  Future<void> _deleteItem(PantryItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: PantryColors.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Delete ingredient?', style: PantryText.heading(19)),
        content: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: item.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const TextSpan(
                text:
                    ' will be removed from your pantry. Use this for '
                    "ingredients you've used up or thrown away.",
              ),
            ],
          ),
          style: const TextStyle(
            fontSize: 14,
            height: 1.6,
            color: Color(0xFF3F3733),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF3F3733),
              side: const BorderSide(color: Color(0xFFD5CBAE)),
              shape: const StadiumBorder(),
            ),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: PantryColors.deepRed,
              shape: const StadiumBorder(),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busyIds.contains(item.id)) return;
    setState(() => _busyIds.add(item.id));
    try {
      await _service.deleteItem(item.id);
      _showSnack('${item.name} was removed from your pantry.');
    } catch (e) {
      _showActionError(e);
    } finally {
      if (mounted) {
        setState(() {
          _busyIds.remove(item.id);
          _selectedIds.remove(item.id);
        });
      }
    }
    _loadAll();
  }

  Future<void> _findRecipes() async {
    setState(() => _findingRecipes = true);
    try {
      final result = await _service.findRecipeKeywords(_selectedIds.toList());
      if (!mounted) return;
      const hint =
          'Set a "Recipe Catalog Name" with the edit button to '
          'include it.';
      if (result.catalogEmpty) {
        _showSnack(
          'The recipe catalog is empty, so there is nothing to search yet.',
          isError: true,
        );
      } else if (result.keywords.isEmpty && result.skipped.isEmpty) {
        _showSnack(
          'There are no ingredients to search with yet. '
          'Expired ingredients are not included.',
          isError: true,
        );
      } else if (result.keywords.isEmpty) {
        _showSnack(
          'None of these were found in the recipe catalog: '
          '${result.skipped.join(', ')}. $hint',
          isError: true,
        );
      } else {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PantryRecipeResultsPage(
              keywords: result.keywords,
              skipped: result.skipped,
            ),
          ),
        );
      }
    } catch (e) {
      _showActionError(e);
    } finally {
      if (mounted) setState(() => _findingRecipes = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      floatingActionButton: _loggedIn
          ? Padding(
              // Keep this action clear of MainScreen's floating navigation.
              padding: const EdgeInsets.only(bottom: 82),
              child: FloatingActionButton.extended(
                onPressed: _addItem,
                backgroundColor: PantryColors.deepRed,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                icon: const Icon(Icons.add),
                label: const Text(
                  'Add Ingredient',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _loadAll,
        color: PantryColors.deepRed,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: _PantryHero()),
            ..._buildBodySlivers(),
            const SliverToBoxAdapter(child: SizedBox(height: 144)),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBodySlivers() {
    if (_checkingLogin) {
      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }
    if (!_loggedIn) {
      return [
        SliverFillRemaining(hasScrollBody: false, child: _buildLoginPrompt()),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.section,
          AppSpacing.page,
          0,
        ),
        sliver: SliverList.list(
          children: [
            _buildSummary(),
            const SizedBox(height: AppSpacing.section),
            _buildToolbar(),
            const SizedBox(height: AppSpacing.item),
            _buildFindButton(),
            const SizedBox(height: AppSpacing.content),
            _buildTableCard(),
            if (_items.isNotEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(6, 14, 6, 0),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text:
                            'Tick the ingredients you want to cook with, '
                            'then tap ',
                      ),
                      TextSpan(
                        text: 'Find recipes from pantry',
                        style: TextStyle(fontStyle: FontStyle.italic),
                      ),
                      TextSpan(
                        text:
                            '. With nothing ticked, every ingredient that '
                            "hasn't expired is used.",
                      ),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: PantryColors.muted,
                  ),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  Widget _buildLoginPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lock_outline,
              size: 56,
              color: PantryColors.darkGreen,
            ),
            const SizedBox(height: 16),
            const Text(
              'Login to track your pantry',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: PantryColors.darkGreen,
              ),
              onPressed: _openLogin,
              child: const Text('Login'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openLogin() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (routeContext) =>
            LoginPage(onLoginSuccess: () => Navigator.pop(routeContext)),
      ),
    );
    if (!mounted) return;
    setState(() => _checkingLogin = true);
    await _checkLogin();
  }

  /// Kartu ringkasan: total bahan dan yang kedaluwarsa dalam 48 jam.
  Widget _buildSummary() {
    final total = _summary?.totalItems;
    final soon = _summary?.expiringSoonCount;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatCard(
              label: 'Total Ingredients',
              value: total,
              unit: total == 1 ? 'item' : 'items',
              note: 'Across fridge, freezer & shelf',
              icon: Icons.shopping_basket_outlined,
              watermark: Icons.eco,
              gradient: const [Color(0xFF2E7D4F), Color(0xFF6DBB8A)],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              label: 'Expiring Soon',
              value: soon,
              unit: soon == 1 ? 'item' : 'items',
              note: 'Within the next 48 hours',
              notePill: true,
              icon: Icons.alarm,
              watermark: Icons.schedule,
              gradient: const [Color(0xFFB3261E), Color(0xFFE57373)],
            ),
          ),
        ],
      ),
    );
  }

  /// .pantry-cta: tombol pill merah + badge jumlah yang dicentang.
  Widget _buildFindButton() {
    final enabled = !_findingRecipes && (_summary?.totalItems ?? 0) > 0;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: PantryColors.deepRed,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled ? _findRecipes : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Find recipes from pantry',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                if (_selectedIds.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    constraints: const BoxConstraints(minWidth: 22),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: const ShapeDecoration(
                      color: PantryColors.cream,
                      shape: StadiumBorder(),
                    ),
                    child: Text(
                      '${_selectedIds.length}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: PantryColors.deepRed,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                if (_findingRecipes)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                else
                  const Icon(
                    Icons.arrow_forward,
                    color: Colors.white,
                    size: 16,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// .pantry-toolbar: panel merah berisi pencarian, Sort by, dan chip kategori.
  Widget _buildToolbar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: PantryColors.deepRed,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 44,
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              onSubmitted: (_) {
                _searchDebounce?.cancel();
                _loadAll();
              },
              maxLength: 100,
              textInputAction: TextInputAction.search,
              style: const TextStyle(fontSize: 14, color: PantryColors.ink),
              decoration: InputDecoration(
                hintText: 'Search spinach, eggs, chicken fillet...',
                hintStyle: const TextStyle(
                  color: Color(0xFF9B948C),
                  fontSize: 14,
                ),
                counterText: '',
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 18),
                suffixIcon: const Icon(
                  Icons.search,
                  color: PantryColors.muted,
                  size: 20,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'Sort by:',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: _buildSortDropdown()),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _categoryChip('', 'All Items'),
              for (final e in PantryChoices.categoryChips.entries)
                _categoryChip(e.key, e.value),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSortDropdown() {
    return Container(
      height: 44,
      padding: const EdgeInsets.only(left: 16, right: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _sort,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF5A4F47)),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          style: const TextStyle(
            color: PantryColors.ink,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          // Item terpilih di menu diberi sorotan, seperti <select> di web
          selectedItemBuilder: (_) => PantryChoices.sorts.values
              .map(
                (label) =>
                    Align(alignment: Alignment.centerLeft, child: Text(label)),
              )
              .toList(),
          items: PantryChoices.sorts.entries
              .map(
                (e) => DropdownMenuItem(
                  value: e.key,
                  child: Text(
                    e.value,
                    style: TextStyle(
                      color: e.key == _sort
                          ? PantryColors.deepRed
                          : PantryColors.ink,
                      fontWeight: e.key == _sort
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value == null || value == _sort) return;
            setState(() => _sort = value);
            _loadAll();
          },
        ),
      ),
    );
  }

  Widget _categoryChip(String value, String label) {
    final selected = _category == value;
    return Material(
      color: selected ? PantryColors.deepRedNight : Colors.white,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          if (selected) return;
          setState(() => _category = value);
          _loadAll();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : PantryColors.ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  /// .pantry-table-card: kartu putih bergaris krem, header panel beige.
  Widget _buildTableCard() {
    final selectable = _items.where((i) => !i.isExpired).toList();
    final allSelected =
        selectable.isNotEmpty &&
        selectable.every((i) => _selectedIds.contains(i.id));

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      // Garis tepi digambar di atas isi supaya tidak tertutup baris bahan
      // di sudut-sudut yang melengkung.
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: PantryColors.line, width: 2),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: PantryColors.panel,
            padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
            child: Row(
              children: [
                _PantryCheckbox(
                  value: allSelected,
                  onChanged: selectable.isEmpty
                      ? null
                      : (value) => setState(() {
                          for (final item in selectable) {
                            value
                                ? _selectedIds.add(item.id)
                                : _selectedIds.remove(item.id);
                          }
                        }),
                ),
                Expanded(
                  child: Text(
                    _items.isEmpty
                        ? 'Ingredients'
                        : 'Ingredients (${_items.length})',
                    style: PantryText.tableHead,
                  ),
                ),
                if (_selectedIds.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(_selectedIds.clear),
                    style: TextButton.styleFrom(
                      foregroundColor: PantryColors.deepRed,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'Clear',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_isLoading && _items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _buildTableMessage(
              title: _error!,
              action: OutlinedButton(
                onPressed: _loadAll,
                style: OutlinedButton.styleFrom(
                  foregroundColor: PantryColors.deepRed,
                  side: const BorderSide(color: Color(0xFFD5CBAE)),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Try again'),
              ),
            )
          else if (_items.isEmpty)
            _buildEmptyState()
          else
            for (final item in _items) _buildRow(item),
        ],
      ),
    );
  }

  /// Pesan kosong sama dengan .pantry-empty di web.
  Widget _buildEmptyState() {
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      return _buildTableMessage(
        title: 'No ingredients match "$query".',
        body: 'Try a different keyword or clear the search.',
        action: TextButton(
          onPressed: () {
            _searchController.clear();
            _loadAll();
          },
          style: TextButton.styleFrom(foregroundColor: PantryColors.deepRed),
          child: const Text(
            'Clear the search',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      );
    }
    if (_category.isNotEmpty && (_summary?.totalItems ?? 0) > 0) {
      final label = PantryChoices.categories[_category] ?? _category;
      return _buildTableMessage(
        title: 'No $label in your pantry yet.',
        body:
            'Pick another category, or set this category when you add or '
            'edit an ingredient.',
      );
    }
    return _buildTableMessage(
      title: 'Your pantry is empty.',
      body: 'Add your first ingredient with the "Add Ingredient" button.',
    );
  }

  Widget _buildTableMessage({
    required String title,
    String? body,
    Widget? action,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: PantryColors.ink,
              fontWeight: FontWeight.w700,
              height: 1.6,
            ),
          ),
          if (body != null)
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: PantryColors.muted, height: 1.6),
            ),
          if (action != null) ...[const SizedBox(height: 8), action],
        ],
      ),
    );
  }

  /// Satu bahan. Ketuk baris untuk mencentang; edit/hapus lewat menu ⋮.
  Widget _buildRow(PantryItem item) {
    final busy = _busyIds.contains(item.id);
    final selected = _selectedIds.contains(item.id);
    final selectable = !item.isExpired;

    void toggle() => setState(() {
      selected ? _selectedIds.remove(item.id) : _selectedIds.add(item.id);
    });

    return Material(
      color: selected ? const Color(0xFFF1FAF3) : Colors.white,
      child: InkWell(
        onTap: selectable ? toggle : null,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: PantryColors.line)),
          ),
          padding: const EdgeInsets.fromLTRB(8, 12, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PantryCheckbox(
                value: selected,
                onChanged: selectable ? (_) => toggle() : null,
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              item.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: item.isExpired
                                    ? PantryColors.muted
                                    : PantryColors.ink,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusPill(item: item),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${item.quantityDisplay} ${item.unitDisplay}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: PantryColors.ink,
                            ),
                          ),
                          TextSpan(text: '  ·  ${item.categoryLabel}'),
                        ],
                      ),
                      style: const TextStyle(
                        fontSize: 13,
                        color: PantryColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _MetaLabel(
                          icon: _storageIcon(item.storage),
                          text: item.storageLabel,
                        ),
                        _MetaLabel(
                          icon: Icons.event_outlined,
                          text: 'Exp ${formatDisplayDate(item.expiryDate)}',
                        ),
                      ],
                    ),
                    if (item.isExpired)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          "Expired · can't be used to find recipes",
                          style: TextStyle(
                            fontSize: 11.5,
                            fontStyle: FontStyle.italic,
                            color: Color(0xFF8E1F14),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: 40,
                child: busy
                    ? const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    : _ItemMenu(
                        itemName: item.name,
                        onEdit: () => _editItem(item),
                        onDelete: () => _deleteItem(item),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _storageIcon(String storage) => switch (storage) {
    'freezer' => Icons.ac_unit,
    'pantry' => Icons.shelves,
    _ => Icons.kitchen_outlined,
  };
}

/// Warna dari static/css/pantry.css.
class PantryColors {
  static const darkGreen = AppColors.forest;
  static const sage = Color(0xFF74A480);
  static const cream = AppColors.cream;
  static const deepRed = AppColors.tomato;
  static const deepRedInk = Color(0xFF5D140B);
  static const deepRedNight = Color(0xFF360C07);
  static const lightGreen = Color(0xFFD2FFE2);
  static const lightPink = Color(0xFFF9CFCA);
  static const panel = Color(0xFFECE5D3);
  static const line = AppColors.border;
  static const cardGreen = Color(0xFFDDFEE1);
  static const cardPink = Color(0xFFFFE9E6);
  static const tileGreen = AppColors.leaf;
  static const ink = AppColors.ink;
  static const muted = AppColors.muted;
}

class PantryText {
  static TextStyle heading(double size, {Color color = PantryColors.ink}) =>
      AppTextStyles.theme.headlineSmall!.copyWith(fontSize: size, color: color);

  static const tableHead = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: Color(0xFF3F3A33),
  );
}

/// .pantry-hero: gradasi krem -> sage -> hijau tua, sudut bawah membulat.
class _PantryHero extends StatelessWidget {
  const _PantryHero();

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        topInset + AppSpacing.section,
        AppSpacing.page,
        AppSpacing.section,
      ),
      decoration: const BoxDecoration(
        // linear-gradient(24deg, ...) di CSS: dari kiri bawah ke kanan atas
        gradient: LinearGradient(
          begin: Alignment(-0.45, 1),
          end: Alignment(0.45, -1),
          // Versi lebih muda dari gradasi web supaya teks tetap terbaca
          colors: [AppColors.cream, AppColors.heroMiddle, AppColors.heroEnd],
          stops: [0, 0.55, 1],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pantry Tracker',
            style: AppTextStyles.pageTitle.copyWith(
              color: PantryColors.deepRedInk,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Track the shelf life of your ingredients with ease. Get cooking '
            'suggestions and early notifications before food goes to waste!',
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Color(0xFF3C4A40),
            ),
          ),
        ],
      ),
    );
  }
}

/// .pantry-stat: kartu ringkasan hijau (total) dan pink (segera habis).
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.note,
    required this.icon,
    required this.watermark,
    required this.gradient,
    this.notePill = false,
  });

  final String label;
  final int? value;
  final String unit;
  final String note;
  final IconData icon;

  /// Ikon besar transparan di pojok kanan bawah kartu.
  final IconData watermark;

  /// Warna gradasi dari kiri bawah (gelap) ke kanan atas (terang).
  final List<Color> gradient;

  /// Tampilkan [note] di dalam pill putih transparan.
  final bool notePill;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: gradient.first.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            bottom: -18,
            child: Icon(
              watermark,
              size: 96,
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 14, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: Colors.white, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value?.toString() ?? '-',
                      style: PantryText.heading(38, color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      unit,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (notePill)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: ShapeDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      note,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  )
                else
                  Text(
                    note,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// .pantry-status: hijau (aman), pink (segera), hitam (lewat).
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.item});

  final PantryItem item;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (item.statusTone) {
      'expired' => (PantryColors.ink, Colors.white),
      'soon' => (PantryColors.lightPink, const Color(0xFF8E1F14)),
      _ => (PantryColors.lightGreen, const Color(0xFF1E6B40)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Text(
        item.statusLabel,
        style: TextStyle(
          color: foreground,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PantryCheckbox extends StatelessWidget {
  const _PantryCheckbox({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onChanged == null ? 0.4 : 1,
      child: Checkbox(
        value: value,
        activeColor: PantryColors.darkGreen,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        side: const BorderSide(color: Color(0xFF8D8578), width: 1.5),
        onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
      ),
    );
  }
}

/// Menu ⋮ di tiap bahan: Edit atau Delete.
class _ItemMenu extends StatelessWidget {
  const _ItemMenu({
    required this.itemName,
    required this.onEdit,
    required this.onDelete,
  });

  final String itemName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Actions for $itemName',
      icon: const Icon(Icons.more_vert, color: Color(0xFF5A4F47)),
      color: Colors.white,
      elevation: 4,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 19, color: PantryColors.ink),
              SizedBox(width: 12),
              Text('Edit', style: TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, size: 19, color: PantryColors.deepRed),
              SizedBox(width: 12),
              Text(
                'Delete',
                style: TextStyle(
                  color: PantryColors.deepRed,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Ikon kecil + teks abu-abu, mis. lokasi simpan dan tanggal kedaluwarsa.
class _MetaLabel extends StatelessWidget {
  const _MetaLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: PantryColors.muted),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 12, color: PantryColors.muted),
        ),
      ],
    );
  }
}
