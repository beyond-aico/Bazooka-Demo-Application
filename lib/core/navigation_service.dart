
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dummy_app/providers/category_provider.dart';

class NavigationService {
  static void navigateToCart(BuildContext context) {
    // افتح تاب السلة (index = 1)
    Provider.of<NavigationProvider>(context, listen: false).setIndex(1);
  }

  static void navigateToProducts(BuildContext context) {
    // افتح تاب التصفّح (index = 0)
    Provider.of<NavigationProvider>(context, listen: false).setIndex(0);
  }

  static Future<void> applyCategoryFilter(BuildContext context, String category) async {
    final nav = Provider.of<NavigationProvider>(context, listen: false);
    nav.setCategory(category); // حدّد القسم
    nav.setIndex(0);           // انتقل لتاب المنتجات
  }
}