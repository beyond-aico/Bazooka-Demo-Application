// lib/providers/assistant_provider.dart
import 'package:flutter/material.dart';
import '../services/assistant_service.dart';
import '../ai_assistant/effects.dart';

class AssistantProvider with ChangeNotifier {
  final AssistantService api;
  AssistantProvider(this.api);

  bool _busy = false;
  bool get busy => _busy;

  String? _lastReply;
  String? get lastReply => _lastReply;

  // --- NEW CODE START ---
  String? _highlightedItemId;
  String? get highlightedItemId => _highlightedItemId;

  void setHighlight(String? itemId) {
    _highlightedItemId = itemId;
    notifyListeners();

    // Optional: auto-clear highlight after a few seconds
    if (itemId != null) {
      Future.delayed(const Duration(seconds: 4), () {
        if (_highlightedItemId == itemId) {
          _highlightedItemId = null;
          notifyListeners();
        }
      });
    }
  }
  // --- NEW CODE END ---

  Future<Map<String, dynamic>> ask(BuildContext context, String text) async {
    // NEW: Clear previous highlight on each new request
    setHighlight(null);

    _busy = true;
    notifyListeners();
    try {
      final res = await api.sendMessage(message: text);

      // Keep last reply for UI
      _lastReply = (res['reply'] as String?)?.trim();

      // Apply all side effects (SnackBar, TTS, cart sync, nav…)
      await AssistantEffects.apply(context, res);

      return res;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
