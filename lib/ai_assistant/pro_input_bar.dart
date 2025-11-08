// lib/ai_assistant/pro_input_bar.dart
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

// --- Enums and Configuration ---
enum _InputMode { text, voice }
const Duration _kTransitionDuration = Duration(milliseconds: 250);

// UX tunables
const _kSlideToCancelThresholdPx = 80.0;   // drag left to cancel
const _kSlideUpToLockThresholdPx = 80.0;   // drag up to lock
const _kSilenceAutoStopAfter = Duration(milliseconds: 1500);
const _kMaxRecord = Duration(minutes: 2);

/// WhatsApp-style input with press-to-record, slide-to-cancel, slide-up lock,
/// auto-send on release/silence, live waveform & a centered toast hint on tap.
class ProInputBar extends StatefulWidget {
  final Future<void> Function(String text) onSendMessage;
  const ProInputBar({super.key, required this.onSendMessage});

  @override
  State<ProInputBar> createState() => _ProInputBarState();
}

class _ProInputBarState extends State<ProInputBar> {
  final TextEditingController _textController = TextEditingController();
  final stt.SpeechToText _stt = stt.SpeechToText();

  // State
  _InputMode _inputMode = _InputMode.voice;
  bool _isRecording = false;
  bool _isSttAvailable = false;
  String _recognizedWords = '';
  double _smoothedAmplitude = 0.0;

  // Timers
  Timer? _recordingTimer;
  Timer? _silenceTimer;
  Timer? _maxTimer;
  Duration _recordingDuration = Duration.zero;

  // Gestures
  Offset? _pressOrigin;
  bool _willCancel = false;
  bool _isLocked = false;

  // Center toast overlay
  OverlayEntry? _toast;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _textController.addListener(_onTextChanged);
    _stt.initialize(onError: (_) {}, onStatus: (_) {}).then((available) {
      if (mounted) setState(() => _isSttAvailable = available);
    });
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _cancelAllTimers();
    _dismissToast();
    _stt.cancel();
    super.dispose();
  }

  // --- Core Logic ---

  void _onTextChanged() {
    final mode = _textController.text.trim().isEmpty ? _InputMode.voice : _InputMode.text;
    if (_inputMode != mode) setState(() => _inputMode = mode);
  }

  Future<void> _onSendText() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    await widget.onSendMessage(text);
    _textController.clear();
    FocusScope.of(context).unfocus();
  }

  void _cancelAllTimers() {
    _recordingTimer?.cancel();
    _silenceTimer?.cancel();
    _maxTimer?.cancel();
  }

  void _startRecording() {
    if (!_isSttAvailable) return;
    _dismissToast();
    HapticFeedback.heavyImpact();
    setState(() {
      _isRecording = true;
      _recognizedWords = '';
      _recordingDuration = Duration.zero;
      _willCancel = false;
      _isLocked = false;
    });

    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _recordingDuration += const Duration(seconds: 1));
    });

    _maxTimer = Timer(_kMaxRecord, _stopAndSendRecording);
    _restartSilenceTimer();

    _stt.listen(
      onResult: (result) {
        if (!mounted) return;
        setState(() => _recognizedWords = result.recognizedWords);
        if (result.finalResult) {
          _stopAndSendRecording();              // auto-send on engine final
        } else {
          _restartSilenceTimer();               // keep alive while talking
        }
      },
      onSoundLevelChange: (level) {
        // Normalize roughly to 0..1
        final normalized = (level + 50).clamp(0, 50) / 50.0;
        if (!mounted) return;
        setState(() {
          _smoothedAmplitude = (_smoothedAmplitude * 0.7) + (normalized * 0.3);
        });
        if (normalized > 0.04) _restartSilenceTimer(); // noise = reset silence timer
      },
      localeId: 'ar_EG',
      listenMode: stt.ListenMode.dictation,
    );
  }

  void _restartSilenceTimer() {
    _silenceTimer?.cancel();
    _silenceTimer = Timer(_kSilenceAutoStopAfter, _stopAndSendRecording);
  }

  Future<void> _stopAndSendRecording() async {
    if (!_isRecording) return;
    _cancelAllTimers();
    await _stt.stop();
    final text = _recognizedWords.trim();
    _resetRecordingState();
    if (text.isNotEmpty) {
      await widget.onSendMessage(text);        // auto-send
    }
  }

  Future<void> _cancelRecording() async {
    if (!_isRecording) return;
    HapticFeedback.mediumImpact();
    _cancelAllTimers();
    await _stt.stop();
    _resetRecordingState();
  }

  void _resetRecordingState() {
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _smoothedAmplitude = 0;
      _recognizedWords = '';
      _willCancel = false;
      _isLocked = false;
      _pressOrigin = null;
    });
  }

  String _formatDuration(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return "${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}";
  }

  // --- Center Toast ---

  void _dismissToast() {
    _toastTimer?.cancel();
    _toastTimer = null;
    _toast?.remove();
    _toast = null;
  }

  void _showCenterToast() {
    if (_isRecording) return; // avoid hint while recording
    _dismissToast(); // reset if already showing

    final overlay = Overlay.of(context);
    if (overlay == null) return;

    HapticFeedback.lightImpact();

    _toast = OverlayEntry(
      builder: (_) => const _CenterToast(
        text: "Hold to record • Slide left to cancel • Slide up to lock",
        duration: Duration(milliseconds: 1600),
      ),
    );

    overlay.insert(_toast!);
    _toastTimer = Timer(const Duration(milliseconds: 1600), _dismissToast);
  }

  // --- Build Methods ---
  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      child: Container(
        padding: const EdgeInsets.all(8),
        color: Theme.of(context).canvasColor,
        child: AnimatedSwitcher(
          duration: _kTransitionDuration,
          child: _isRecording ? _buildRecordingView() : _buildTypingView(),
        ),
      ),
    );
  }

  Widget _buildTypingView() {
    return Row(
      key: const ValueKey('typing_view'),
      children: [
        Expanded(
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(24),
            ),
            child: TextField(
              controller: _textController,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _onSendText(),
              decoration: const InputDecoration(
                hintText: "Type a message",
                border: InputBorder.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _buildMicOrSendButton(),
      ],
    );
  }

  Widget _buildRecordingView() {
    return Row(
      key: const ValueKey('recording_view'),
      children: [
        IconButton(
          icon: Icon(Icons.delete, color: Colors.red[700], size: 28),
          onPressed: _cancelRecording,
          tooltip: 'Cancel',
        ),
        Text(
          _formatDuration(_recordingDuration),
          style: TextStyle(color: Colors.grey.shade700, fontSize: 16),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: 20, child: _Waveform(amplitude: _smoothedAmplitude)),
              const SizedBox(height: 2),
              if (_recognizedWords.isNotEmpty)
                Text(
                  _recognizedWords,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black54),
                )
              else
                AnimatedOpacity(
                  opacity: 0.7,
                  duration: const Duration(milliseconds: 150),
                  child: Text(
                    _isLocked
                        ? "Recording… tap stop to send"
                        : _willCancel
                            ? "Release to cancel"
                            : "Slide left to cancel • Slide up to lock",
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (_isLocked)
          FloatingActionButton(
            heroTag: 'stopFab',
            onPressed: _stopAndSendRecording,
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: const Icon(Icons.stop, color: Colors.white),
          ),
      ],
    );
  }

  Widget _buildMicOrSendButton() {
    return SizedBox(
      width: 48,
      height: 48,
      child: AnimatedSwitcher(
        duration: _kTransitionDuration,
        transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
        child: _inputMode == _InputMode.text ? _buildSendButton() : _buildMicButton(),
      ),
    );
  }

  Widget _buildSendButton() {
    return FloatingActionButton(
      heroTag: 'sendFab',
      key: const ValueKey('send'),
      onPressed: _onSendText,
      backgroundColor: Theme.of(context).colorScheme.primary,
      elevation: 2,
      child: const Icon(Icons.send, color: Colors.white),
    );
  }

  Widget _buildMicButton() {
    // WhatsApp-style: hold to record, slide left to cancel, slide up to lock
    return GestureDetector(
      onTap: _showCenterToast, // <-- centered toast every tap
      onLongPressStart: (details) {
        _pressOrigin = details.globalPosition;
        _startRecording();
      },
      onLongPressMoveUpdate: (details) {
        if (_pressOrigin == null) return;
        final dx = details.globalPosition.dx - _pressOrigin!.dx;
        final dy = details.globalPosition.dy - _pressOrigin!.dy;

        final willCancel = dx <= -_kSlideToCancelThresholdPx && !_isLocked;
        final lock = dy <= -_kSlideUpToLockThresholdPx;

        if (willCancel != _willCancel || lock != _isLocked) {
          setState(() {
            _willCancel = willCancel;
            if (lock) _isLocked = true; // once locked, stay locked
          });
          if (_willCancel) HapticFeedback.selectionClick();
          if (lock) HapticFeedback.heavyImpact();
        }
      },
      onLongPressEnd: (_) async {
        if (_isLocked) return;               // still recording hands-free
        if (_willCancel) {
          await _cancelRecording();
        } else {
          await _stopAndSendRecording();     // auto-send on release
        }
      },
      child: AnimatedScale(
        duration: const Duration(milliseconds: 150),
        scale: _isRecording ? 1.08 : 1.0,
        child: FloatingActionButton(
          heroTag: 'micFab',
          key: const ValueKey('mic'),
          onPressed: null, // only long-press starts recording
          backgroundColor: Theme.of(context).colorScheme.primary,
          elevation: 2,
          child: Icon(_isLocked ? Icons.lock : Icons.mic, color: Colors.white),
        ),
      ),
    );
  }
}

// --- Center Toast overlay widget ---

class _CenterToast extends StatefulWidget {
  final String text;
  final Duration duration;
  const _CenterToast({
    required this.text,
    required this.duration,
  });

  @override
  State<_CenterToast> createState() => _CenterToastState();
}

class _CenterToastState extends State<_CenterToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 160));
  late final Animation<double> _fade =
      CurvedAnimation(parent: _ac, curve: Curves.easeOutCubic);
  late final Animation<double> _scale =
      Tween(begin: 0.98, end: 1.0).chain(CurveTween(curve: Curves.easeOutBack)).animate(_ac);

  @override
  void initState() {
    super.initState();
    _ac.forward();
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Fullscreen overlay with centered toast card
    return Positioned(
      left: 25,
      bottom: 150,
      child: IgnorePointer(
        ignoring: true,
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 320),
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  widget.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.25,decoration: TextDecoration.none),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- Waveform Widget ---
class _Waveform extends StatelessWidget {
  final double amplitude;
  const _Waveform({required this.amplitude});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _WaveformPainter(amplitude, Theme.of(context).colorScheme.primary),
      size: Size.infinite,
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final double amplitude;
  final Color color;
  final Paint _paint;

  _WaveformPainter(this.amplitude, this.color) : _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    _paint..color = color..strokeWidth = 2..strokeCap = StrokeCap.round;

    final middleY = size.height / 2;
    final maxBarHeight = size.height / 2;
    const barWidth = 2.5;
    const barSpacing = 1.5;

    final barCount = (size.width / (barWidth + barSpacing)).floor();
    if (barCount <= 0) return;

    for (int i = 0; i < barCount; i++) {
      final sineInput =
          (i / barCount * math.pi * 1.5) - (amplitude * math.pi * 1.5);
      final heightFactor = (math.sin(sineInput).abs());
      final barHeight =
          (2 + amplitude * maxBarHeight * heightFactor).clamp(2.0, maxBarHeight);
      final x = i * (barWidth + barSpacing);
      canvas.drawLine(
        Offset(x, middleY - barHeight),
        Offset(x, middleY + barHeight),
        _paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) =>
      amplitude != oldDelegate.amplitude;
}
