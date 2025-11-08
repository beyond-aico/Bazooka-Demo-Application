import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/config.dart';
import '../utils/failure.dart';
import 'api_service.dart';
import 'package:dummy_app/models/cart_item.dart';
import 'package:dummy_app/models/product.dart';

class RestApiService implements ApiService {
  final String baseUrl;
  RestApiService({String? baseUrl})
      : baseUrl = baseUrl ??
            AppConfig.baseUrl(
              isAndroid: _isAndroid,
              isWeb: kIsWeb,
            );

  static bool get _isAndroid {
    try { return Platform.isAndroid; } catch (_) { return false; }
  }

  // --- helpers ---
  Future<Map<String, dynamic>> _getJson(Uri uri, {Duration? timeout}) async {
    try {
      final r = await http.get(uri).timeout(timeout ?? const Duration(seconds: 12));
      if (r.statusCode != 200) {
        throw Failure.fromHttp(r.statusCode, r.body);
      }
      return jsonDecode(r.body) as Map<String, dynamic>;
    } on Failure {
      rethrow;
    } catch (e) {
      throw Failure('Network error. Please check connection.');
    }
  }

  Future<Map<String, dynamic>> _postJson(Uri uri, Map<String, dynamic> body,
      {Duration? timeout}) async {
    try {
      final r = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: jsonEncode(body))
          .timeout(timeout ?? const Duration(seconds: 15));
      if (r.statusCode != 200) {
        throw Failure.fromHttp(r.statusCode, r.body);
      }
      return jsonDecode(r.body) as Map<String, dynamic>;
    } on Failure {
      rethrow;
    } catch (_) {
      throw Failure('Network error. Please check connection.');
    }
  }

  // --- RestApiService impl ---
  @override
  Future<List<Product>> getProducts({String? category}) async {
    final uri = Uri.parse('$baseUrl/menu').replace(
      queryParameters: (category != null && category != 'All Products')
          ? {'category': category}
          : null,
    );
    final data = await _getJson(uri);
    final items = (data['items'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    return items.map((m) => Product.fromJson(m, (m['id'] ?? '').toString())).toList();
  }

  @override
  Future<void> syncCart(List<CartItem> items) async {
    final uri = Uri.parse('$baseUrl/cart');
    await _postJson(uri, {
      'items': items.map((e) => e.toJson()).toList(),
    });
  }

  @override
  Future<bool> health() async {
    final uri = Uri.parse('$baseUrl/health');
    try {
      final r = await http.get(uri).timeout(const Duration(seconds: 6));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> payload) async {
    final uri = Uri.parse('$baseUrl/orders');
    return _postJson(uri, payload, timeout: const Duration(seconds: 20));
  }

  @override
  Future<Map<String, dynamic>> getOrder(String id) async {
    final uri = Uri.parse('$baseUrl/orders/$id');
    return _getJson(uri);
  }

  @override
  Future<List<Map<String, dynamic>>> listOrders({int limit = 20}) async {
    final uri = Uri.parse('$baseUrl/orders')
        .replace(queryParameters: {'limit': '$limit', 'order': 'desc'});
    final data = await _getJson(uri);
    final list = (data['orders'] as List?) ?? const [];
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  @override
  Future<List<String>> getCategories() async {
    final uri = Uri.parse('$baseUrl/categories');
    final data = await _getJson(uri);
    return (data['categories'] as List?)?.cast<String>() ?? const <String>[];
  }
  
  @override
    Future<List<Map<String, dynamic>>> getCart() async {
    final uri = Uri.parse('$baseUrl/cart');
    final data = await _getJson(uri);
    final raw = (data['items'] as List?) ?? const [];
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}
