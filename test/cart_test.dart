import 'package:flutter_test/flutter_test.dart';
import 'package:meva_market/data/mock_data.dart';
import 'package:meva_market/models/cart.dart';

void main() {
  test('catalog and detail additions merge without mutating old snapshots', () {
    final cart = Cart();
    final apple = kProducts.first;
    cart.add(apple);
    final snapshot = cart.items;
    cart.add(apple, quantity: 2);
    expect(snapshot.single.quantity, 1);
    expect(cart.items.single.quantity, 3);
    expect(cart.items.single.totalPrice, apple.price * 3);
    expect(cart.count, 3);
    cart.adjust(apple.id, -3);
    expect(cart.items, isEmpty);
  });

  test('invalid additions and removed lines cannot corrupt the cart', () {
    final cart = Cart();
    expect(() => cart.add(kProducts.first, quantity: -1), throwsArgumentError);
    cart.add(kProducts.first);
    cart.add(kProducts.last, quantity: 2);
    cart.remove(kProducts.first.id);
    cart.adjust(kProducts.first.id, 1);
    expect(cart.count, 2);
    cart.clear();
    expect(cart.count, 0);
  });
}
