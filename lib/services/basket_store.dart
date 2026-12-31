import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mock_data.dart';
import '../models/cart.dart';

class LocalOrder {
  const LocalOrder(this.date, this.total, this.lines, this.receipt);
  final DateTime date;
  final int total;
  final Map<String, int> lines;
  final String? receipt;

  Map<String, Object?> toJson() => {
    'date': date.toUtc().toIso8601String(), 'total': total,
    'lines': lines, 'receipt': receipt,
  };
}

class BasketStore {
  BasketStore(String phone)
      : _key = 'market.v1.${sha256.convert(utf8.encode(phone.replaceAll(RegExp(r'[^0-9]'), '')))}';

  final String _key;
  final cart = Cart();
  final saved = <String>{};
  final history = <LocalOrder>[];
  static Future<void> _queue = Future<void>.value();

  Map<String, int> get lines => {
    for (final row in cart.items) row.product.id: row.quantity,
  };

  static Map<String, int> _readLines(Object? data) {
    final result = <String, int>{};
    if (data is Map) {
      for (final product in kProducts) {
        final count = data[product.id];
        if (count is int && count > 0 && count <= Cart.limit) {
          result[product.id] = count;
        }
      }
    }
    return result;
  }

  Future<void> restore() async {
    await _queue;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.get(_key);
    if (raw is! String) return;
    final data = jsonDecode(raw);
    if (data is! Map) return;
    final quantities = _readLines(data['lines']);
    cart.clear();
    saved.clear();
    history.clear();
    final favorites = data['saved'];
    for (final product in kProducts) {
      final q = quantities[product.id];
      if (q != null) cart.add(product, quantity: q);
      if (favorites is List && favorites.contains(product.id)) saved.add(product.id);
    }
    final records = data['history'];
    if (records is! List) return;
    for (final row in records.take(30)) {
      if (row is! Map) continue;
      final date = DateTime.tryParse('${row['date']}');
      final total = row['total'];
      final receipt = row['receipt'];
      final entries = _readLines(row['lines']);
      if (date == null || total is! int || total < 0 || entries.isEmpty) continue;
      if (receipt != null && receipt is! String) continue;
      history.add(LocalOrder(date.toLocal(), total, entries, receipt as String?));
    }
  }

  void complete(int total, String? receipt) {
    history.insert(0, LocalOrder(DateTime.now(), total, lines, receipt));
    if (history.length > 30) history.removeLast();
    cart.clear();
  }

  Future<void> save() {
    final encoded = jsonEncode({
      'lines': lines, 'saved': saved.toList(), 'history': history,
    });
    final next = _queue.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(_key, encoded)) {
        throw StateError('Local storage unavailable');
      }
    });
    _queue = next.catchError((Object _) {});
    return next;
  }
}
