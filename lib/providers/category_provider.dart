import 'package:flutter/material.dart';

/// Holds the current tab index and the currently selected category.
/// No assistant logic; purely presentation/UX state.
class NavigationProvider with ChangeNotifier {
  int _currentIndex = 0;
  String? _selectedCategory = 'All Products';

  int get currentIndex => _currentIndex;
  String? get selectedCategory => _selectedCategory;

  /// Set bottom nav index; optionally switch category at the same time.
  void setIndex(int index) {
    _currentIndex = index;
    notifyListeners();
  }

  /// Set/clear category filter. Use 'All Products' to show everything.
  void setCategory(String? category) {
    _selectedCategory = category?.isNotEmpty == true ? category : 'All Products';
    notifyListeners();
  }

  void goToCart() => setIndex(1);
}
