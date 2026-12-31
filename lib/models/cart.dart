import 'cart_item.dart';
import 'product.dart';

class Cart {
  static const limit = 99;
  int quantityOf(String id) => _lines[id]?.quantity ?? 0;

  final _lines = <String, CartItem>{};

  List<CartItem> get items => List.unmodifiable(_lines.values);
  int get count => _lines.values.fold<int>(0, (sum, row) => sum + row.quantity);

  void add(Product product, {int quantity = 1}) {
    if (quantity <= 0) throw ArgumentError.value(quantity, 'quantity');
    final previous = _lines[product.id]?.quantity ?? 0;
    if (previous + quantity > limit) throw RangeError.value(quantity);
    _lines[product.id] = CartItem(product: product, quantity: previous + quantity);
  }

  void adjust(String id, int delta) {
    final row = _lines[id];
    if (row == null) return;
    final quantity = row.quantity + delta;
    if (quantity > limit) throw RangeError.value(quantity);
    if (quantity <= 0) {
      remove(id);
    } else {
      _lines[id] = CartItem(product: row.product, quantity: quantity);
    }
  }

  void remove(String id) => _lines.remove(id);
  void clear() => _lines.clear();
}
