import 'package:flutter/material.dart';
import 'package:leftover_mobile/models/shopping_item.dart';
import 'package:leftover_mobile/screens/login_page.dart';
import 'package:leftover_mobile/services/auth_storage.dart';
import 'package:leftover_mobile/services/shopping_service.dart';
import 'package:leftover_mobile/theme/app_design.dart';
import 'package:leftover_mobile/widgets/shopping/shopping_add_form.dart';
import 'package:leftover_mobile/widgets/shopping/shopping_colors.dart';
import 'package:leftover_mobile/widgets/shopping/shopping_filter_tabs.dart';
import 'package:leftover_mobile/widgets/shopping/shopping_header.dart';
import 'package:leftover_mobile/widgets/shopping/shopping_item_tile.dart';

/// Membuat [ShoppingService] dari token login. Bisa diganti saat pengujian.
typedef ShoppingServiceFactory = ShoppingService Function(String token);

/// Membaca token login. Default-nya [AuthStorage.getToken].
typedef TokenReader = Future<String?> Function();

/// Smart Shopping List: tambah barang, centang "Sudah Dibeli" secara instan,
/// filter per status, dan pindahkan barang tercoret ke Pantry Tracker.
/// Hanya bisa dipakai setelah login.
class ShoppingListPage extends StatefulWidget {
  const ShoppingListPage({super.key, this.serviceFactory, this.tokenReader});

  final ShoppingServiceFactory? serviceFactory;
  final TokenReader? tokenReader;

  @override
  State<ShoppingListPage> createState() => _ShoppingListPageState();
}

class _ShoppingListPageState extends State<ShoppingListPage> {
  ShoppingService? _service;
  String? _serviceToken;

  /// Token dari [AuthStorage] (disimpan saat login); `null` = belum login.
  String? _token;
  bool _checkingAuth = true;

  List<ShoppingItem> _items = [];
  ShoppingFilter _filter = ShoppingFilter.all;
  bool _isLoading = false;
  bool _isAdding = false;
  bool _isTransferring = false;
  String? _error;

  /// ID barang yang sedang diproses ke server (centang/hapus).
  final Set<int> _busyIds = {};

  List<ShoppingItem> get _pending =>
      _items.where((item) => !item.isPurchased).toList();
  List<ShoppingItem> get _purchased =>
      _items.where((item) => item.isPurchased).toList();

  List<ShoppingItem> get _visibleItems => switch (_filter) {
    ShoppingFilter.all => _items,
    ShoppingFilter.pending => _pending,
    ShoppingFilter.purchased => _purchased,
  };

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  @override
  void dispose() {
    _service?.close();
    super.dispose();
  }

  /// Baca token dari [AuthStorage], lalu muat daftar belanja kalau sudah login.
  Future<void> _loadToken() async {
    String? token;
    try {
      token = await (widget.tokenReader ?? AuthStorage.getToken)();
    } catch (_) {
      token = null;
    }
    if (!mounted) return;
    setState(() {
      _token = (token == null || token.trim().isEmpty) ? null : token;
      _checkingAuth = false;
    });
    if (_token != null) _fetchItems();
  }

  ShoppingService _serviceFor(String token) {
    if (_service == null || _serviceToken != token) {
      _service?.close();
      _service = (widget.serviceFactory ?? _defaultService)(token);
      _serviceToken = token;
    }
    return _service!;
  }

  static ShoppingService _defaultService(String token) =>
      ShoppingService(token: token);

  /// Service untuk user yang sedang login. Kalau sesi sudah habis,
  /// tampilkan layar login dan kembalikan `null`.
  ShoppingService? get _api {
    final token = _token;
    return token == null ? null : _serviceFor(token);
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? ShoppingColors.danger
              : ShoppingColors.success,
        ),
      );
  }

  void _handleError(String action, Object error) {
    if (!mounted) return;
    if (error is ShoppingApiException && error.isUnauthorized) {
      // Token tidak berlaku lagi: tampilkan layar login lagi.
      setState(() {
        _token = null;
        _items = [];
      });
    }
    _showSnackBar('$action: $error', isError: true);
  }

  Future<void> _fetchItems() async {
    final api = _api;
    if (api == null) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final items = await api.fetchItems();
      if (!mounted) return;
      setState(() => _items = items);
    } on ShoppingApiException catch (e) {
      if (!mounted) return;
      if (e.isUnauthorized) {
        _handleError('Failed to load shopping list', e);
      } else {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<bool> _addItem(String name, String quantity) async {
    final api = _api;
    if (api == null) return false;

    setState(() => _isAdding = true);
    try {
      final result = await api.addItem(name: name, quantity: quantity);
      if (!mounted) return false;
      final item = result.item;
      final exists = _items.any((i) => i.id == item.id);

      setState(() {
        // "tahu", "Tahu", "TAHU" -> server menambah jumlah barang lama,
        // jadi ganti barisnya, bukan menambah barang baru.
        _items = exists ? _replaced(item) : [item, ..._items];
      });
      _showSnackBar(
        result.merged
            ? '${item.name} quantity updated to ${item.quantity}.'
            : '${item.name} added to your shopping list.',
      );
      return true;
    } catch (e) {
      _handleError('Failed to add item', e);
      return false;
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  /// Instant check: barang langsung dicoret di layar, baru disimpan ke
  /// server. Kalau server gagal, status dikembalikan seperti semula.
  Future<void> _togglePurchased(ShoppingItem item) async {
    if (_busyIds.contains(item.id)) return;
    final api = _api;
    if (api == null) return;

    setState(() {
      _busyIds.add(item.id);
      _items = _replaced(item.copyWith(isPurchased: !item.isPurchased));
    });

    try {
      final updated = await api.togglePurchased(item.id);
      if (!mounted) return;
      setState(() => _items = _replaced(updated));
    } catch (e) {
      if (mounted) setState(() => _items = _replaced(item));
      _handleError('Failed to update status', e);
    } finally {
      if (mounted) setState(() => _busyIds.remove(item.id));
    }
  }

  List<ShoppingItem> _replaced(ShoppingItem updated) => [
    for (final item in _items) item.id == updated.id ? updated : item,
  ];

  Future<void> _deleteItem(ShoppingItem item) async {
    if (_busyIds.contains(item.id)) return;
    final api = _api;
    if (api == null) return;

    setState(() => _busyIds.add(item.id));
    try {
      await api.deleteItem(item.id);
      if (!mounted) return;
      setState(() => _items = _items.where((i) => i.id != item.id).toList());
      _showSnackBar('${item.name} removed from your shopping list.');
    } catch (e) {
      _handleError('Failed to delete item', e);
    } finally {
      if (mounted) setState(() => _busyIds.remove(item.id));
    }
  }

  Future<void> _transferToPantry() async {
    final count = _purchased.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Move to Kitchen Stock?'),
        content: Text(
          '$count purchased ${count == 1 ? 'item' : 'items'} will be added to '
          'Pantry Tracker and removed from your shopping list. The estimated '
          'expiry is 7 days, which you can change in Pantry.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: ShoppingColors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Move'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final api = _api;
    if (api == null) return;

    setState(() => _isTransferring = true);
    try {
      final movedIds = (await api.transferPurchasedToPantry()).toSet();
      if (!mounted) return;
      setState(() {
        _items = _items.where((i) => !movedIds.contains(i.id)).toList();
      });
      _showSnackBar(
        '${movedIds.length} ${movedIds.length == 1 ? 'item' : 'items'} moved '
        'to kitchen stock. Check the expiry dates in Pantry!',
      );
    } catch (e) {
      _handleError('Failed to move items', e);
    } finally {
      if (mounted) setState(() => _isTransferring = false);
    }
  }

  Future<void> _openLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (routeContext) =>
            LoginPage(onLoginSuccess: () => Navigator.pop(routeContext)),
      ),
    );
    if (!mounted) return;
    setState(() => _checkingAuth = true);
    await _loadToken();
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = _token != null;
    final purchasedCount = _purchased.length;
    // Selama ada centang/hapus yang belum selesai, tunggu dulu supaya
    // data yang dipindah ke Pantry sama dengan yang terlihat.
    final canTransfer =
        purchasedCount > 0 && _busyIds.isEmpty && !_isTransferring;

    return Scaffold(
      body: RefreshIndicator(
        color: ShoppingColors.green,
        onRefresh: loggedIn ? _fetchItems : () async {},
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: ShoppingHeader(
                showTransferButton: loggedIn,
                purchasedCount: purchasedCount,
                isTransferring: _isTransferring,
                onTransfer: canTransfer ? _transferToPantry : null,
              ),
            ),
            if (_checkingAuth)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: ShoppingColors.green),
                ),
              )
            else if (!loggedIn)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _LoginPrompt(onLogin: _openLogin),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                sliver: SliverList.list(
                  children: [
                    ShoppingAddForm(
                      onSubmit: _addItem,
                      isSubmitting: _isAdding,
                    ),
                    const SizedBox(height: 16),
                    ShoppingFilterTabs(
                      selected: _filter,
                      onChanged: (filter) => setState(() => _filter = filter),
                      allCount: _items.length,
                      pendingCount: _items.length - purchasedCount,
                      purchasedCount: purchasedCount,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverToBoxAdapter(child: _buildListPanel()),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildListPanel() {
    final Widget content;
    if (_isLoading && _items.isEmpty) {
      content = const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: CircularProgressIndicator(color: ShoppingColors.green),
        ),
      );
    } else if (_error != null && _items.isEmpty) {
      content = _PanelMessage(
        message: _error!,
        action: TextButton.icon(
          onPressed: _fetchItems,
          icon: const Icon(Icons.refresh),
          label: const Text('Try again'),
        ),
      );
    } else if (_visibleItems.isEmpty) {
      content = _PanelMessage(
        message: switch (_filter) {
          ShoppingFilter.all =>
            'Your shopping list is empty. Add the ingredients you need above.',
          ShoppingFilter.pending => 'Everything has been purchased.',
          ShoppingFilter.purchased => 'No items crossed out yet.',
        },
      );
    } else {
      final items = _visibleItems;
      content = Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            ShoppingItemTile(
              key: ValueKey(items[i].id),
              item: items[i],
              isBusy: _busyIds.contains(items[i].id),
              onToggle: () => _togglePurchased(items[i]),
              onDelete: () => _deleteItem(items[i]),
            ),
          ],
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD6DFD7), Color(0xFF7D9E89)],
        ),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: content,
      ),
    );
  }
}

class _PanelMessage extends StatelessWidget {
  const _PanelMessage({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: ShoppingColors.cream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: ShoppingColors.muted, height: 1.4),
          ),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.lock_outline, size: 52, color: ShoppingColors.muted),
          const SizedBox(height: 12),
          const Text(
            'Please log in to use Smart Shopping List.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: ShoppingColors.muted),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onLogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: ShoppingColors.green,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 56, color: AppColors.forest),
            const SizedBox(height: 16),
            const Text(
              'Login to use your shopping list',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.forest),
              onPressed: onLogin,
              child: const Text('Login'),
            ),
          ],
        ),
      ),
    );
  }
}
