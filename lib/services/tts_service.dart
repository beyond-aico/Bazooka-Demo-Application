import 'dart:async';
import 'elevenlabs_tts.dart';
//import '../secrets.dart';

/// Singleton facade used across the app.
class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  ElevenLabsTTS? _engine;
  bool _inited = false;

  Future<void> init({
    String? apiKey,
    String? voiceId,
    String? modelId,
  }) async {
    if (_inited) return;
    // _engine = ElevenLabsTTS(
    //   apiKey: apiKey ?? Secrets.elevenLabsApiKey,
    //   voiceId: voiceId ?? Secrets.elevenLabsVoiceId,
    //   modelId: modelId ?? Secrets.elevenLabsModelId,
    // );
    _inited = true;
  }

  Future<void> speak(String text, {void Function()? onComplete}) async {
    final e = _engine;
    if (e == null || text.trim().isEmpty) return;
    await e.speak(text.trim(), onComplete: onComplete);
  }

  Future<void> stop() async => _engine?.stop();

  Future<void> dispose() async {
    await _engine?.dispose();
    _engine = null;
    _inited = false;
  }

  void setVoice(String v) => _engine?.setVoice(v);
  void setModel(String m) => _engine?.setModel(m);
}