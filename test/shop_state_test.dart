import 'package:flutter_test/flutter_test.dart';
import 'package:meva_market/data/mock_data.dart';
import 'package:meva_market/models/catalog.dart';
import 'package:meva_market/services/basket_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('search works across languages and combines filters', () {
    for (final q in [' olma ', 'RED   APPLE', 'яблоко']) {
      expect(selectProducts(kProducts, query: q).single.id, '1');
    }
    expect(selectProducts(kProducts, favorites: {'1'}, category: 'Tropik'), isEmpty);
    expect(selectProducts(kProducts, sort: CatalogSort.high).first.price, 55000);
    expect(selectProducts(kProducts, sort: CatalogSort.low).first.price, 15000);
  });

  test('restore current prices and isolate phone profiles', () async {
    final first = BasketStore('+998 90 000 00 01');
    first.cart.add(kProducts.first, quantity: 3);
    first.saved.add('1');
    await first.save();
    final same = BasketStore('998900000001');
    await same.restore();
    expect(same.cart.count, 3);
    expect(same.saved, contains('1'));
    final other = BasketStore('998900000002');
    await other.restore();
    expect(other.cart.count, 0);
    expect(other.saved, isEmpty);
  });

  test('checkout persists history and empty cart in a single snapshot', () async {
    final store = BasketStore('12345678');
    store.cart.add(kProducts.first, quantity: 2);
    final earlier = store.save();
    store.complete(45000, null);
    await store.save();
    await earlier;
    final loaded = BasketStore('12345678');
    await loaded.restore();
    expect(loaded.cart.count, 0);
    expect(loaded.history.single.total, 45000);
    expect(loaded.history.single.lines['1'], 2);
    expect(loaded.history.single.receipt, isNull);
  });

  test('client respects maximum order quantity without partial changes', () {
    final cart = BasketStore('12345678').cart;
    cart.add(kProducts.first, quantity: 99);
    expect(() => cart.add(kProducts.first), throwsRangeError);
    expect(() => cart.adjust('1', 1), throwsRangeError);
    expect(cart.count, 99);
  });
}
