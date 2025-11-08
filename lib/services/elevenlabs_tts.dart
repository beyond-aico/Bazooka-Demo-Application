// lib/services/elevenlabs_tts.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart'; // needed for debugPrint
import 'package:http/http.dart' as http;

class ElevenLabsTTS {
  final AudioPlayer _player = AudioPlayer();
  String apiKey;
  String voiceId;
  String modelId;

  Function()? _onComplete;
  bool _stoppedManually = false;

  ElevenLabsTTS({
    required this.apiKey,
    required this.voiceId,
    required this.modelId,
  }) {
    _player.onPlayerComplete.listen((_) {
      if (_stoppedManually) return;
      final cb = _onComplete;
      _onComplete = null;
      cb?.call();
    });
  }

  Future<void> speak(String text, {Function()? onComplete}) async {
    _stoppedManually = false;
    _onComplete = onComplete;

    try { await _player.stop(); } catch (_) {}

    if (apiKey.isEmpty) {
      debugPrint('[TTS] Error: ElevenLabs API Key is empty.');
      return;
    }

    debugPrint('[TTS] Fetching audio for: "${text.substring(0, text.length > 20 ? 20 : text.length)}..."');
    final bytes = await _synthesize(text);
    
    if (bytes == null || bytes.isEmpty) {
      debugPrint('[TTS] Failed to synthesize audio.');
      // Trigger onComplete so the app doesn't hang if it was waiting
      final cb = _onComplete;
      _onComplete = null;
      cb?.call();
      return;
    }

    debugPrint('[TTS] Audio received (${bytes.length} bytes), playing...');
    await _player.play(BytesSource(bytes));
  }

  Future<void> stop() async {
    _stoppedManually = true;
    _onComplete = null;
    try { await _player.stop(); } catch (_) {}
  }

  Future<void> dispose() async {
    try { await _player.dispose(); } catch (_) {}
  }

  Future<Uint8List?> _synthesize(String text) async {
    final url = Uri.parse('https://api.elevenlabs.io/v1/text-to-speech/$voiceId');

    try {
      final res = await http.post(
        url,
        headers: {
          "xi-api-key": apiKey,
          "accept": "audio/mpeg",
          "content-type": "application/json",
        },
        body: jsonEncode({
          "text": text,
          "model_id": modelId,
          "voice_settings": {
            "stability": 0.45,
            "similarity_boost": 0.75,
            "style": 0.0,
            "use_speaker_boost": true
          }
        }),
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return res.bodyBytes;
      } else {
        // THIS IS THE IMPORTANT PART FOR DEBUGGING
        debugPrint('[TTS] API Error ${res.statusCode}: ${res.body}');
        return null;
      }
    } catch (e) {
      debugPrint('[TTS] Network Error: $e');
      return null;
    }
  }

  void setVoice(String newVoiceId) => voiceId = newVoiceId;
  void setModel(String newModelId) => modelId = newModelId;
}