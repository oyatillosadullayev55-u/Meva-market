import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import '../models/cart_item.dart';

class OrderApi {
  static const endpoint = String.fromEnvironment('ORDER_URL');
  static const delivery = 15000;
  static int total(List<CartItem> items) =>
      items.fold<int>(delivery, (sum, item) => sum + item.totalPrice.round());

  final String url;
  final http.Client _client;
  String? _previous;
  String? _key;

  OrderApi({this.url = endpoint, http.Client? client})
      : _client = client ?? http.Client();

  void dispose() => _client.close();

  Future<String> submit(List<CartItem> items) async {
    final uri = Uri.parse(url);
    if (!uri.isScheme('https') || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      throw const FormatException('HTTPS endpoint required');
    }
    final lines = {for (final row in items) row.product.id: row.quantity};
    if (lines.isEmpty || lines.values.any((q) => q < 1 || q > 99)) {
      throw const FormatException('Invalid quantity');
    }
    final sorted = lines.keys.toList()..sort();
    final signature = jsonEncode({for (final key in sorted) key: lines[key]});
    if (_previous != signature) {
      final random = Random.secure();
      _key = List.generate(16, (_) => random.nextInt(256)
          .toRadixString(16).padLeft(2, '0')).join();
      _previous = signature;
    }
    final expected = total(items);
    final response = await _client.post(uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'items': lines, 'total': expected, 'request_id': _key}),
    ).timeout(const Duration(seconds: 12));
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw http.ClientException('Order rejected', uri);
    }
    final data = jsonDecode(response.body);
    if (data is! Map || data['total'] != expected ||
        data['receipt'] is! String ||
        !RegExp(r'^[a-f0-9]{32}$').hasMatch(data['receipt'] as String)) {
      throw const FormatException('Invalid receipt');
    }
    _previous = null;
    return data['receipt'] as String;
  }
}
