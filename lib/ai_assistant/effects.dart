// lib/ai_assistant/effects.dart init
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/navigation_service.dart';
import '../models/cart_model.dart';
import '../services/tts_service.dart';
import '../providers/assistant_provider.dart'; // NEW: for setHighlight()

/// Applies the Assistant API's response (reply and effects) to the UI.
class AssistantEffects {
  /// `res` is the JSON response from the backend's `/assistant/drive` endpoint.
  static Future<void> apply(BuildContext context, Map<String, dynamic> res) async {
    final reply = (res['reply'] ?? '').toString().trim();

    _showReply(context, reply);
    _playSpeech(context, reply);
    await _handleEffects(context, res['effects']);
  }

  static void _showReply(BuildContext context, String reply) {
    if (reply.isNotEmpty && context.mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(reply), duration: const Duration(seconds: 3)),
      );
    }
  }

  static void _playSpeech(BuildContext context, String reply) {
    if (reply.isNotEmpty && context.mounted) {
      // Fire-and-forget TTS call for the reply text.
      TtsService.instance.speak(reply);
    }
  }

  static Future<void> _handleEffects(BuildContext context, dynamic effectsPayload) async {
    final effects = (effectsPayload is Map<String, dynamic>) ? effectsPayload : const <String, dynamic>{};
    if (effects.isEmpty || !context.mounted) return;

    final cartModel = context.read<CartModel>();

    await _handleCartEffects(effects['cart'], cartModel);
    await _handleNavigationEffects(context, effects);
  }

  static Future<void> _handleCartEffects(dynamic cartEffect, CartModel cartModel) async {
    if (cartEffect is Map && cartEffect['updated'] == true) {
      await cartModel.syncFromBackend();
    }
  }

  static Future<void> _handleNavigationEffects(BuildContext context, Map<String, dynamic> effects) async {
    // --- Category Navigation ---
    String? categoryToNavigate;

    final categoryEffect = effects['category'] as Map<String, dynamic>?;
    if (categoryEffect != null && categoryEffect['name'] is String) {
      categoryToNavigate = categoryEffect['name'] as String?;
    }

    final navEffect = effects['nav'] as Map<String, dynamic>?;
    if (navEffect != null && navEffect['category'] is String) {
      categoryToNavigate ??= navEffect['category'] as String?;
    }

    if (categoryToNavigate != null && categoryToNavigate.trim().isNotEmpty && context.mounted) {
      await NavigationService.applyCategoryFilter(context, categoryToNavigate.trim());
      return;
    }

    // --- Cart Screen Navigation (for SHOW_CART and CHECKOUT) ---
    final checkoutEffect = effects['checkout'] as Map<String, dynamic>?;
    if (checkoutEffect != null && context.mounted) {
      NavigationService.navigateToCart(context);
      return;
    }

    final viewEffect = effects['view'] as Map<String, dynamic>?;
    if (viewEffect != null && viewEffect['screen'] == 'cart' && context.mounted) {
      NavigationService.navigateToCart(context);
    }

    // --- Highlight Effect (NEW) ---
    final highlightEffect = effects['highlight'] as Map<String, dynamic>?;
    if (highlightEffect != null && highlightEffect['itemId'] is String && context.mounted) {
      final itemId = highlightEffect['itemId'] as String;
      context.read<AssistantProvider>().setHighlight(itemId);
    }
  }
}
