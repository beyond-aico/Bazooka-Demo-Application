// bazook ui/lib/providers/menu_provider.dart

import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../services/api_service.dart';

enum MenuStatus { initial, loading, loaded, error }

class MenuProvider with ChangeNotifier {
  final ApiService apiService;

  MenuProvider(this.apiService) {
    // Fetch data immediately when the provider is created.
    fetchMenuAndCategories();
  }

  MenuStatus _status = MenuStatus.initial;
  MenuStatus get status => _status;

  List<Product> _allProducts = [];
  List<Product> get allProducts => _allProducts;

  List<String> _categories = [];
  List<String> get categories => _categories;

  String? _error;
  String? get error => _error;

  Future<void> fetchMenuAndCategories() async {
    if (_status == MenuStatus.loading) return;

    _status = MenuStatus.loading;
    _error = null;
    notifyListeners();

    try {
      // Fetch both in parallel for speed.
      final results = await Future.wait([
        apiService.getProducts(),
        apiService.getCategories(),
      ]);

      _allProducts = results[0] as List<Product>;
      _categories = results[1] as List<String>;
      _status = MenuStatus.loaded;
    } catch (e) {
      _error = e.toString();
      _status = MenuStatus.error;
      if (kDebugMode) {
        print('[MenuProvider] Failed to fetch data: $e');
      }
    } finally {
      notifyListeners();
    }
  }
}