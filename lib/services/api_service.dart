import 'package:dummy_app/models/cart_item.dart';
import 'package:dummy_app/models/product.dart';

abstract class ApiService {
  // Products
  Future<List<Product>> getProducts({String? category});

  // Cart
  Future<void> syncCart(List<CartItem> items);
  Future<List<Map<String, dynamic>>> getCart();

  // Health
  Future<bool> health();

  // Orders
  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> payload);
  Future<Map<String, dynamic>> getOrder(String id);
  Future<List<Map<String, dynamic>>> listOrders({int limit = 20}); // NEW

  // Categories
  Future<List<String>> getCategories();
}
