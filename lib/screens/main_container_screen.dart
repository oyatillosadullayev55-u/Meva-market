import 'package:flutter/material.dart';
import '../models/product.dart';
import '../models/cart.dart';
import '../services/basket_store.dart';
import '../services/order_api.dart';
import '../l10n/app_localizations.dart';
import 'home_screen.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';

class MainContainerScreen extends StatefulWidget {
  final String userName;
  final String userPhone;
  final AppLanguage language;
  final ThemeMode themeMode;
  final Function(AppLanguage) onLanguageChanged;
  final Function(ThemeMode) onThemeChanged;
  final VoidCallback onLogout;

  const MainContainerScreen({
    super.key,
    required this.userName,
    required this.userPhone,
    required this.language,
    required this.themeMode,
    required this.onLanguageChanged,
    required this.onThemeChanged,
    required this.onLogout,
  });

  @override
  State<MainContainerScreen> createState() => _MainContainerScreenState();
}

class _MainContainerScreenState extends State<MainContainerScreen> {
  int _currentIndex = 0;
  late final _store = BasketStore(widget.userPhone);
  Cart get _cart => _store.cart;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      await _store.restore();
    } catch (_) {
      _message('storageError');
    }
    if (mounted) setState(() => _loading = false);
  }

  void _message(String key) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations(widget.language).get(key))));
  }

  Future<void> _save() async {
    try {
      await _store.save();
    } catch (_) {
      _message('storageError');
    }
  }

  void _toggle(String id) {
    setState(() {
      if (!_store.saved.add(id)) _store.saved.remove(id);
    });
    _save();
  }

  final _api = OrderApi();
  bool _busy = false;

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  Future<void> _checkout() async {
    if (_busy || _cart.count == 0) return;
    final l = AppLocalizations(widget.language);
    ScaffoldMessenger.of(context).clearSnackBars();
    final items = _cart.items;
    const demo = OrderApi.endpoint == '';
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.get('cart'), style: Theme.of(sheet).textTheme.headlineSmall),
              for (final row in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.get(row.product.nameKey)),
                  subtitle: Text('${row.quantity} × ${row.product.price.toStringAsFixed(0)} UZS'),
                  trailing: Text('${row.totalPrice.toStringAsFixed(0)} UZS'),
                ),
              const Divider(),
              Text('${l.get("deliveryFee")} · ${OrderApi.delivery} UZS'),
              const SizedBox(height: 8),
              Text('${l.get("total")} · ${OrderApi.total(items)} UZS',
                  style: Theme.of(sheet).textTheme.titleLarge),
              const SizedBox(height: 16),
              Text(l.get(demo ? 'demoNote' : 'orderNote')),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(sheet, true),
                child: Text(l.get(demo ? 'demoAction' : 'checkout')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheet, false),
                child: Text(l.get('backToCart')),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    if (items.length != _cart.items.length ||
        items.any((row) => _cart.quantityOf(row.product.id) != row.quantity)) return;
    setState(() => _busy = true);
    String? receipt;
    try {
      if (!demo) receipt = await _api.submit(items);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.get('submitError'))),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    setState(() => _store.complete(OrderApi.total(items), receipt));
    await _save();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.get(demo ? 'orderSuccess' : 'savedOrder')),
        content: SelectableText(receipt ?? l.get('orderSuccessDesc')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  void _addToCart(Product product, {int quantity = 1}) {
    final l10n = AppLocalizations(widget.language);
    if (_cart.quantityOf(product.id) + quantity > Cart.limit) {
      _message('maxQty');
      return;
    }
    setState(() => _cart.add(product, quantity: quantity));
    _save();
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                product.imageUrl,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Icon(Icons.shopping_bag, color: Colors.white),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.get('addedToCart'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                  ),
                  Text(
                    '${l10n.get(product.nameKey)} ($quantity ${product.unit == 'kg' ? l10n.get('unitKg') : l10n.get('unitDona')})',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: l10n.get('cart'),
          textColor: Colors.amberAccent,
          onPressed: () {
            if (!mounted) return;
            setState(() {
              _currentIndex = 1;
            });
          },
        ),
        backgroundColor: Colors.green.shade800,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _updateCartQuantity(String id, int delta) {
    final next = _cart.quantityOf(id) + delta;
    if (next > Cart.limit) {
      _message('maxQty');
      return;
    }
    if (next <= 0) {
      _removeCartItem(id);
      return;
    }
    setState(() => _cart.adjust(id, delta));
    _save();
  }

  void _removeCartItem(String id) {
    final row = _cart.items.firstWhere((item) => item.product.id == id);
    setState(() => _cart.remove(id));
    _save();
    final l = AppLocalizations(widget.language);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(l.get('removed')),
        action: SnackBarAction(
          label: l.get('undo'),
          onPressed: () {
            if (mounted && !_busy) _addToCart(row.product, quantity: row.quantity);
          },
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations(widget.language);

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final List<Widget> screens = [
      HomeScreen(
        language: widget.language,
        onAddToCart: _addToCart,
        favorites: _store.saved,
        onFavorite: _toggle,
      ),
      CartScreen(
        language: widget.language,
        cartItems: _cart.items,
        onUpdateQuantity: _updateCartQuantity,
        onRemoveItem: _removeCartItem,
        onCheckout: _checkout,
      ),
      ProfileScreen(
        history: _store.history,
        userName: widget.userName,
        userPhone: widget.userPhone,
        language: widget.language,
        themeMode: widget.themeMode,
        onLanguageChanged: widget.onLanguageChanged,
        onThemeChanged: widget.onThemeChanged,
        onLogout: widget.onLogout,
      ),
    ];

    return Scaffold(
      body: Stack(
        children: [
          AbsorbPointer(absorbing: _busy, child: IndexedStack(index: _currentIndex, children: screens)),
          if (_busy) const Center(child: CircularProgressIndicator()),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          if (_busy) return;
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            selectedIcon: const Icon(Icons.storefront),
            label: l10n.get('market'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _cart.count > 0,
              label: Text(_cart.count.toString()),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _cart.count > 0,
              label: Text(_cart.count.toString()),
              child: const Icon(Icons.shopping_cart),
            ),
            label: l10n.get('cart'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l10n.get('profile'),
          ),
        ],
      ),
    );
  }
}
