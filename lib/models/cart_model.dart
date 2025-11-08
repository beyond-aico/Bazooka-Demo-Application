import 'dart:collection';
import 'package:flutter/foundation.dart';

import '../services/rest_api_service.dart';
import 'product.dart';
import 'cart_item.dart';

/// CartModel — single source of truth for the cart state.
/// Persists via RestApiService only (no direct Firestore).
class CartModel with ChangeNotifier {
  CartModel({required this.apiService});

  final RestApiService apiService;

  final List<CartItem> _items = [];
  UnmodifiableListView<CartItem> get items => UnmodifiableListView(_items);

  int get itemCount => _items.fold<int>(0, (sum, it) => sum + it.quantity);
  double get totalPrice =>
      _items.fold<double>(0, (sum, it) => sum + it.totalPrice);

  /// Pull current cart from backend.
  Future<void> syncFromBackend() async {
    try {
      final list = await apiService.getCart(); // [{item:{...}, quantity:n}, ...]
      _items
        ..clear()
        ..addAll(_parseBackendItems(list));
      notifyListeners();
      if (kDebugMode) {
        print('[CartModel] syncFromBackend -> ${_items.length} items');
      }
    } catch (e) {
      if (kDebugMode) print('[CartModel] syncFromBackend error: $e');
      rethrow;
    }
  }

  /// Backwards-compat alias if some code calls loadCart().
  Future<void> loadCart() => syncFromBackend();

  /// Add qty (default 1). If exists, increments; else inserts.
  
  Future<void> addItem(Product product, {int qty = 1}) async {
    if (qty <= 0) return;
    final snapshot = List<CartItem>.from(_items);

    final idx = _indexOf(product.id);
    if (idx >= 0) {
      final cur = _items[idx];
      _items[idx] = CartItem(item: cur.item, quantity: cur.quantity + qty);
    } else {
      _items.add(CartItem(item: product, quantity: qty));
    }
    notifyListeners();

    try {
      await _persist();
    } catch (e) {
      _restore(snapshot);
      rethrow;
    }
  }

  /// Remove exactly one unit; remove row if hits 0.
  Future<void> removeOne(Product product) async {
    final idx = _indexOf(product.id);
    if (idx < 0) return;

    final snapshot = List<CartItem>.from(_items);
    final cur = _items[idx];
    if (cur.quantity > 1) {
      _items[idx] = CartItem(item: cur.item, quantity: cur.quantity - 1);
    } else {
      _items.removeAt(idx);
    }
    notifyListeners();

    try {
      await _persist();
    } catch (e) {
      _restore(snapshot);
      rethrow;
    }
  }

  /// Remove the product row completely
  
  Future<void> removeAll(Product product) async {
    final snapshot = List<CartItem>.from(_items);
    _items.removeWhere((c) => c.item.id == product.id);
    notifyListeners();

    try {
      await _persist();
    } catch (e) {
      _restore(snapshot);
      rethrow;
    }
  }

  /// Set exact quantity; removes if qty <= 0.
  Future<void> setQuantity(Product product, int qty) async {
    final snapshot = List<CartItem>.from(_items);
    final idx = _indexOf(product.id);

    if (idx < 0 && qty > 0) {
      _items.add(CartItem(item: product, quantity: qty));
    } else if (idx >= 0 && qty > 0) {
      _items[idx] = CartItem(item: _items[idx].item, quantity: qty);
    } else if (idx >= 0 && qty <= 0) {
      _items.removeAt(idx);
    }
    notifyListeners();

    try {
      await _persist();
    } catch (e) {
      _restore(snapshot);
      rethrow;
    }
  }

  /// Clear all items.
  Future<void> clearCart() async {
    if (_items.isEmpty) return;
    final snapshot = List<CartItem>.from(_items);
    _items.clear();
    notifyListeners();

    try {
      await _persist();
    } catch (e) {
      _restore(snapshot);
      rethrow;
    }
  }

  /* ---------------- helpers ---------------- */

  int _indexOf(String productId) =>
      _items.indexWhere((c) => c.item.id == productId);

  Future<void> _persist() async {
    await apiService.syncCart(_items);
    if (kDebugMode) {
      print('[CartModel] _persist -> ${_items.map((e) => e.toJson()).toList()}');
    }
  }

  void _restore(List<CartItem> snapshot) {
    _items
      ..clear()
      ..addAll(snapshot);
    notifyListeners();
    if (kDebugMode) print('[CartModel] rollback applied');
  }

  List<CartItem> _parseBackendItems(List<Map<String, dynamic>> backendItems) {
    final out = <CartItem>[];
    for (final row in backendItems) {
      try {
        final prodMap = Map<String, dynamic>.from(row['item'] as Map);
        final productId = (prodMap['id'] ?? '').toString();
        final product = Product.fromJson(prodMap, productId);
        final qty = (row['quantity'] is int)
            ? (row['quantity'] as int)
            : int.tryParse('${row['quantity']}') ?? 1;
        out.add(CartItem(item: product, quantity: qty));
      } catch (e) {
        if (kDebugMode) print('[CartModel] skip malformed row: $e');
      }
    }
    return out;
  }
}
