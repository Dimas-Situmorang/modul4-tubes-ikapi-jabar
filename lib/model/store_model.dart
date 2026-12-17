import 'package:flutter/foundation.dart';

import '../models/book.dart';

class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    required this.book,
    required this.buyer,
    required this.email,
    required this.payment,
  });
  final String id, buyer, email, payment;
  final Book book;
}

class IkapiStoreModel extends ChangeNotifier {
  final List<PurchaseOrder> _orders = [];
  List<PurchaseOrder> get orders => List.unmodifiable(_orders);
  int get totalOrders => _orders.length;
  int get totalValue => _orders.fold(0, (sum, item) => sum + item.book.price);
  Map<String, int> get ordersByCategory {
    final result = <String, int>{};
    for (final book in demoBooks) {
      result.putIfAbsent(book.category, () => 0);
    }
    for (final order in _orders) {
      result.update(
        order.book.category,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    return result;
  }

  void addOrder(PurchaseOrder order) {
    _orders.insert(0, order);
    notifyListeners();
  }
}
