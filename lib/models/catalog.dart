import '../l10n/app_localizations.dart';
import 'product.dart';

enum CatalogSort { low, high, stars }

String _clean(String text) => text.toLowerCase()
    .replaceAll(RegExp("[‘’ʻʼ`']"), '')
    .trim().replaceAll(RegExp(r'\s+'), ' ');

List<Product> selectProducts(Iterable<Product> products, {
  String query = '',
  String? category,
  Set<String>? favorites,
  CatalogSort? sort,
}) {
  final words = _clean(query).split(' ');
  final result = products.where((product) {
    if (category != null && product.categoryKey != category) return false;
    if (favorites != null && !favorites.contains(product.id)) return false;
    final names = _clean(AppLanguage.values.map(
      (lang) => AppLocalizations(lang).get(product.nameKey),
    ).join(' '));
    return words.every((word) => names.contains(word));
  }).toList();
  if (sort != null) {
    result.sort((a, b) {
      final comparison = switch (sort) {
        CatalogSort.low => a.price.compareTo(b.price),
        CatalogSort.high => b.price.compareTo(a.price),
        CatalogSort.stars => b.rating.compareTo(a.rating),
      };
      return comparison != 0 ? comparison : a.id.compareTo(b.id);
    });
  }
  return result;
}
