import 'dart:async';

abstract class SttService {
  Stream<SttEvent> get stream;
  Future<void> init();
  Future<void> start({List<String>? phraseHints});
  Future<void> stop();
  Future<void> dispose();
}

class SttEvent {
  final String text;
  final bool isFinal;
  SttEvent(this.text, {this.isFinal = false});
}
