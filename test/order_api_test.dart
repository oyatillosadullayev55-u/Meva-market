import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meva_market/data/mock_data.dart';
import 'package:meva_market/models/cart_item.dart';
import 'package:meva_market/services/order_api.dart';

void main() {
  test('retry keeps request ID, new purchase rotates it', () async {
    final ids = <String>[];
    final api = OrderApi(url: 'https://example.test/orders',
        client: MockClient((request) async {
      final payload = jsonDecode(request.body) as Map<String, dynamic>;
      ids.add(payload['request_id'] as String);
      expect(payload['total'], 45000);
      if (ids.length == 1) return http.Response('{}', 503);
      return http.Response('{"receipt":"1234567890abcdef1234567890abcdef","total":45000}', 200);
    }));
    addTearDown(api.dispose);
    final items = [CartItem(product: kProducts.first, quantity: 2)];
    await expectLater(api.submit(items), throwsA(isA<http.ClientException>()));
    await api.submit(items);
    await api.submit(items);
    expect(ids.first, ids[1]);
    expect(ids.last, isNot(ids.first));
  });
}
