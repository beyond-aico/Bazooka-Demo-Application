// lib/ai_assistant/voice_input_button.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

enum VoiceInputState { idle, holding, locked }

class VoiceInputButton extends StatefulWidget {
  const VoiceInputButton({
    super.key,
    required this.onFinalResult,
    required this.onStateChange,
    required this.onAmplitudeChange,
    this.localeId = 'ar_EG',
  });

  final Future<void> Function(String text) onFinalResult;
  final void Function(VoiceInputState state) onStateChange;
  final void Function(double amplitude) onAmplitudeChange;
  final String localeId;

  @override
  State<VoiceInputButton> createState() => VoiceInputButtonState();
}

class VoiceInputButtonState extends State<VoiceInputButton> with TickerProviderStateMixin {
  final stt.SpeechToText _stt = stt.SpeechToText();
  bool _isAvailable = false;
  VoiceInputState _currentState = VoiceInputState.idle;
  String _partialText = '';
  String _lastRecognizedText = '';

  // Timers
  Timer? _longPressTimer;
  Timer? _silenceTimer;
  Timer? _speechDetectionTimer; // Timer to know when user has stopped talking

  // Gesture Details
  double _dragStartY = 0.0;
  double _dragCurrentY = 0.0;

  // Animation Controllers
  late AnimationController _micScaleController;
  late Animation<double> _micScaleAnimation;
  late AnimationController _pulseController; // For the simulated waveform

  void _updateState(VoiceInputState newState) {
    if (_currentState == newState) return;
    _currentState = newState;
    widget.onStateChange(newState);
  }

  @override
  void initState() {
    super.initState();
    _initSpeech();
    
    _micScaleController = AnimationController(vsync: this, duration: const Duration(milliseconds: 200))
      ..addListener(() => setState(() {}));
    _micScaleAnimation = Tween<double>(begin: 1.0, end: 1.3)
        .animate(CurvedAnimation(parent: _micScaleController, curve: Curves.easeInOut));
        
    // --- NEW: PULSE ANIMATION ---
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..addListener(() {
        // This will send a looping 0.0 -> 1.0 -> 0.0 value to the parent
        widget.onAmplitudeChange(_pulseController.value);
      });
  }

  Future<void> _initSpeech() async {
    _isAvailable = await _stt.initialize();
    if (mounted) setState(() {});
  }
  
  void _onLongPressStart(LongPressStartDetails details) {
    if (!_isAvailable || _currentState != VoiceInputState.idle) return;
    _longPressTimer = Timer(const Duration(milliseconds: 200), () {
      _dragStartY = details.globalPosition.dy;
      _dragCurrentY = _dragStartY;
      _startListening();
      _updateState(VoiceInputState.holding);
      _micScaleController.forward();
    });
  }

  void _onLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (_currentState != VoiceInputState.holding) return;
    _dragCurrentY = details.globalPosition.dy;
    if ((_dragStartY - _dragCurrentY) > 60) {
      _updateState(VoiceInputState.locked);
      _micScaleController.reverse();
    }
  }
  
  void _onLongPressEnd(LongPressEndDetails details) {
    _longPressTimer?.cancel();
    if (_currentState == VoiceInputState.holding) stopAndSend();
  }

  void _resetSilenceTimer() {
    _silenceTimer?.cancel();
    if (_currentState == VoiceInputState.locked) {
      _silenceTimer = Timer(const Duration(milliseconds: 1500), stopAndSend);
    }
  }

  Future<void> _startListening() async {
    await _stt.stop();
    _partialText = '';
    _lastRecognizedText = '';
    _stt.listen(
      localeId: widget.localeId,
      onResult: (result) {
        _partialText = result.recognizedWords;
        if (_lastRecognizedText != result.recognizedWords) {
          _lastRecognizedText = result.recognizedWords;
          _resetSilenceTimer();
          
          // --- NEW: Control the pulse animation based on speech recognition ---
          if (!_pulseController.isAnimating) {
            _pulseController.repeat(reverse: true);
          }
          // Reset timer that detects when user has stopped talking
          _speechDetectionTimer?.cancel();
          _speechDetectionTimer = Timer(const Duration(milliseconds: 300), () {
            _pulseController.stop();
            widget.onAmplitudeChange(0); // Make the wave go flat
          });
        }
      },
      listenFor: const Duration(minutes: 2),
    );
    _resetSilenceTimer();
  }

  Future<void> stopAndSend() async {
    if (_currentState == VoiceInputState.idle) return;
    final textToSend = _partialText.trim();
    
    // We call reset first, so the UI updates instantly
    _resetToIdle(); 

    if (textToSend.isNotEmpty) {
      await widget.onFinalResult(textToSend);
    }
  }

  Future<void> cancel() async {
    _resetToIdle();
  }
  
  void _resetToIdle() async {
    _silenceTimer?.cancel();
    _speechDetectionTimer?.cancel();
    _pulseController.stop();
    await _stt.stop();
    
    _partialText = '';
    _micScaleController.reverse();
    widget.onAmplitudeChange(0);
    _updateState(VoiceInputState.idle);
  }
  
  @override
  void dispose() {
    _longPressTimer?.cancel();
    _silenceTimer?.cancel();
    _speechDetectionTimer?.cancel();
    _stt.cancel();
    _micScaleController.dispose();
    _pulseController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: _onLongPressStart,
      onLongPressMoveUpdate: _onLongPressMoveUpdate,
      onLongPressEnd: _onLongPressEnd,
      onLongPressCancel: cancel,
      child: Transform.scale(
        scale: _micScaleAnimation.value,
        child: CircleAvatar(
          radius: 24,
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: const Icon(Icons.mic, color: Colors.white),
        ),
      ),
    );
  }
}