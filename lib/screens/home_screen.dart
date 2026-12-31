import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/product.dart';
import '../models/catalog.dart';
import '../data/mock_data.dart';
import '../widgets/product_card.dart';
import '../l10n/app_localizations.dart';

class HomeScreen extends StatefulWidget {
  final AppLanguage language;
  final Function(Product, {int quantity}) onAddToCart;

  final Set<String> favorites;
  final ValueChanged<String> onFavorite;

  const HomeScreen({
    super.key, required this.language, required this.onAddToCart,
    required this.favorites, required this.onFavorite,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  String? _category;
  CatalogSort? _sort;
  bool _savedOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _search.clear();
      _category = null;
      _sort = null;
      _savedOnly = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations(widget.language);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final products = selectProducts(kProducts, query: _search.text,
      category: _category, sort: _sort,
      favorites: _savedOnly ? widget.favorites : null,
    );
    final active = _savedOnly || _category != null ||
        _sort != null || _search.text.isNotEmpty;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF103D30), Color(0xFF196548)],
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                  ),
                  child: Column(children: [
                    Row(children: [
                      const Icon(Icons.eco_rounded, color: Color(0xFFCEEE91), size: 32),
                      const SizedBox(width: 10),
                      Expanded(child: Text(l.get('appTitle'),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800, color: Colors.white))),
                      IconButton(
                        tooltip: l.get('saved'),
                        isSelected: _savedOnly,
                        onPressed: () => setState(() => _savedOnly = !_savedOnly),
                        icon: Badge(
                          isLabelVisible: widget.favorites.isNotEmpty,
                          label: Text('${widget.favorites.length}'),
                          child: Icon(_savedOnly ? Icons.favorite : Icons.favorite_border,
                             color: _savedOnly ? const Color(0xFFCEEE91) : Colors.white),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        filled: true, fillColor: colors.surface,
                        border: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        hintText: l.get('searchHint'),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _search.text.isEmpty ? null : IconButton(
                          tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                          onPressed: () => setState(_search.clear),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final category in <String?>[null, ...kProducts.map((p) => p.categoryKey).toSet()])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(l.get(category ?? 'all')),
                            selected: _category == category,
                            onSelected: (_) => setState(() => _category = category),
                          ),
                        ),
                    ]),
                  ),
                  Row(children: [
                    Expanded(child: Text(
                      '${l.get(_savedOnly ? "saved" : "allFruits")} · ${products.length}',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    )),
                    if (active) IconButton(
                      tooltip: l.get('reset'), onPressed: _reset,
                      icon: const Icon(Icons.filter_alt_off_outlined),
                    ),
                    PopupMenuButton<CatalogSort>(
                      tooltip: l.get('sortBy'),
                      initialValue: _sort,
                      icon: Icon(Icons.sort, color: _sort == null ? null : colors.primary),
                      onSelected: (value) => setState(() => _sort = value),
                      itemBuilder: (_) => [
                        for (final sort in CatalogSort.values)
                          PopupMenuItem(value: sort, child: Text(l.get(sort.name))),
                      ],
                    ),
                  ]),
                ]),
              )),
              if (products.isEmpty)
                SliverToBoxAdapter(child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(children: [
                    Icon(Icons.search_off, size: 48, color: colors.primary),
                    const SizedBox(height: 12),
                    Text(l.get('nothing'), textAlign: TextAlign.center),
                    TextButton(onPressed: _reset, child: Text(l.get('reset'))),
                  ]),
                ))
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverLayoutBuilder(builder: (context, box) {
                    final width = box.crossAxisExtent;
                    final count = (width / (scale > 1.3 ? 240 : 145)).floor().clamp(1, 5).toInt();
                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: count,
                        mainAxisExtent: (width / count).clamp(140, 245).toDouble() + 125 * scale.clamp(1, 4).toDouble(),
                        mainAxisSpacing: 14, crossAxisSpacing: 12,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final product = products[index];
                        return ProductCard(
                          key: ValueKey(product.id),
                          product: product, language: widget.language,
                          favorite: widget.favorites.contains(product.id),
                          onFavorite: () => widget.onFavorite(product.id),
                          onAdd: () => widget.onAddToCart(product),
                          onTap: () async {
                            final quantity = await context.push<int>('/product-detail', extra: product);
                            if (mounted && quantity != null && quantity > 0) {
                              widget.onAddToCart(product, quantity: quantity);
                            }
                          },
                        );
                      }, childCount: products.length),
                    );
                  }),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
