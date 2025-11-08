// lib/ai_assistant/whatsapp_input_bar.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'dart:math' as math;

enum RecordingState {
  idle,
  holding,
  slidingCancel,
  locked,
}

class WhatsAppInputBar extends StatefulWidget {
  final Future<void> Function(String text) onSendMessage;
  const WhatsAppInputBar({super.key, required this.onSendMessage});

  @override
  State<WhatsAppInputBar> createState() => _WhatsAppInputBarState();
}

class _WhatsAppInputBarState extends State<WhatsAppInputBar> with TickerProviderStateMixin {
  final TextEditingController _textController = TextEditingController();
  final stt.SpeechToText _stt = stt.SpeechToText();

  RecordingState _recordingState = RecordingState.idle;
  bool _showSendButton = false;
  bool _isSttAvailable = false;
  String _recognizedWords = '';

  // Timers & Duration
  Timer? _recordingTimer;
  Timer? _silenceTimer; // THE FIX: This timer will trigger the auto-send
  Duration _recordingDuration = Duration.zero;

  // Animation & Gestures
  late AnimationController _micScaleController;
  late AnimationController _slideCancelController;
  Offset _longPressPosition = Offset.zero;
  double _smoothedAmplitude = 0;

  @override
  void initState() {
    super.initState();
    _textController.addListener(() {
      final hasText = _textController.text.isNotEmpty;
      if (hasText != _showSendButton) setState(() => _showSendButton = hasText);
    });
    _stt.initialize().then((available) => setState(() => _isSttAvailable = available));

    _micScaleController = AnimationController(vsync: this, duration: const Duration(milliseconds: 200));
    _slideCancelController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  }

  void _handleSendText() {
    if (_textController.text.trim().isEmpty) return;
    widget.onSendMessage(_textController.text.trim());
    _textController.clear();
    FocusScope.of(context).unfocus();
  }

  void _onLongPressStart(LongPressStartDetails details) {
    if (!_isSttAvailable) return;
    _longPressPosition = details.globalPosition;
    setState(() => _recordingState = RecordingState.holding);
    _micScaleController.forward();
    _startRecording();
  }

  void _onLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (_recordingState == RecordingState.locked) return;

    final position = details.globalPosition;
    final offsetX = position.dx - _longPressPosition.dx;
    final offsetY = position.dy - _longPressPosition.dy;
    
    if (offsetY < -60) {
      _micScaleController.reverse();
      // When we transition to locked, we start the silence timer for the first time.
      if (_recordingState != RecordingState.locked) {
        setState(() => _recordingState = RecordingState.locked);
        _resetSilenceTimer(); 
      }
    } else if (offsetX < -60) {
      if (_recordingState != RecordingState.slidingCancel) {
        setState(() => _recordingState = RecordingState.slidingCancel);
        _slideCancelController.forward();
      }
    } else {
       if (_recordingState == RecordingState.slidingCancel) {
        setState(() => _recordingState = RecordingState.holding);
        _slideCancelController.reverse();
      }
    }
  }

  void _onLongPressEnd(LongPressEndDetails details) {
    if (_recordingState == RecordingState.holding) {
      _sendRecording();
    } else if (_recordingState == RecordingState.slidingCancel) {
      _cancelRecording();
    }
  }
  
  void _startRecording() {
    _recordingDuration = Duration.zero;
    _recognizedWords = '';
    _recordingTimer?.cancel();
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _recordingDuration += const Duration(seconds: 1));
    });

    _stt.listen(
      onResult: (result) {
        // THE FIX: If new words are recognized, reset the silence timer.
        if (_recognizedWords != result.recognizedWords) {
          _resetSilenceTimer();
        }
        setState(() => _recognizedWords = result.recognizedWords);
      },
      onSoundLevelChange: (level) {
        final normalized = (level + 50).clamp(0, 50) / 50.0;
        setState(() => _smoothedAmplitude = (_smoothedAmplitude * 0.7) + (normalized * 0.3));
      },
      localeId: 'ar_EG',
    );
  }

  // THE FIX: The core logic for the silence timer.
  void _resetSilenceTimer() {
    _silenceTimer?.cancel();
    // Only run the timer if we are in the 'locked' state.
    if (_recordingState == RecordingState.locked) {
      _silenceTimer = Timer(const Duration(milliseconds: 1500), () {
        // If this timer fires, the user has been silent. Send the recording.
        _sendRecording();
      });
    }
  }

  Future<void> _sendRecording() async {
    // Prevent sending if we're not in a recording state.
    if (_recordingState == RecordingState.idle) return;
    await _stt.stop();
    final text = _recognizedWords.trim();
    if (text.isNotEmpty) widget.onSendMessage(text);
    _resetState();
  }
  
  Future<void> _cancelRecording() async {
    await _stt.stop();
    _resetState();
  }

  void _resetState() {
    _recordingTimer?.cancel();
    _silenceTimer?.cancel(); // THE FIX: Always cancel timers on reset.
    _micScaleController.reverse();
    _slideCancelController.reverse();
    setState(() {
      _recordingState = RecordingState.idle;
      _recordingDuration = Duration.zero;
      _smoothedAmplitude = 0;
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _stt.cancel();
    _recordingTimer?.cancel();
    _silenceTimer?.cancel(); // THE FIX: Ensure timer is cancelled on dispose.
    _micScaleController.dispose();
    _slideCancelController.dispose();
    super.dispose();
  }
  
  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        color: Theme.of(context).canvasColor,
        constraints: const BoxConstraints(minHeight: 60),
        child: Stack(
          alignment: Alignment.centerRight,
          children: [
            _buildStandardInputBar(),
            if (_recordingState != RecordingState.idle) _buildRecordingBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildStandardInputBar() {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(24)),
            child: TextField(
              controller: _textController,
              decoration: const InputDecoration(hintText: "Ask or type command...", border: InputBorder.none),
            ),
          ),
        ),
        const SizedBox(width: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
          child: _showSendButton ? _buildSendButton() : _buildMicButton(),
        ),
      ],
    );
  }
  
  Widget _buildRecordingBar() {
     return AnimatedBuilder(
      animation: _slideCancelController,
      builder: (context, child) {
        final slideValue = _slideCancelController.value;
        return Transform.translate(
          offset: Offset(-slideValue * 100, 0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(24)),
            child: _recordingState == RecordingState.locked ? _buildLockedView() : _buildHoldingView(),
          ),
        );
      },
    );
  }

  Widget _buildHoldingView() {
     return Row(
      children: [
        const Icon(Icons.mic, color: Colors.red),
        const SizedBox(width: 8),
        Text(_formatDuration(_recordingDuration), style: const TextStyle(color: Colors.black54)),
        Expanded(
          child: SizedBox(
            height: 48,
            child: WaveformPainter(amplitude: _smoothedAmplitude)
          )
        ),
        const Text(" < Slide to cancel", style: TextStyle(color: Colors.black54)),
      ],
    );
  }

  Widget _buildLockedView() {
    return Row(
      children: [
        IconButton(
          icon: Icon(Icons.delete, color: Colors.red[700]),
          onPressed: _cancelRecording,
        ),
        Text(_formatDuration(_recordingDuration), style: const TextStyle(color: Colors.black54)),
        Expanded(
          child: SizedBox(
            height: 48,
            child: WaveformPainter(amplitude: _smoothedAmplitude, color: Colors.red.withOpacity(0.8))
          ),
        ),
        CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: IconButton(
            icon: const Icon(Icons.send, color: Colors.white),
            onPressed: _sendRecording,
          ),
        )
      ],
    );
  }

  Widget _buildSendButton() {
    return CircleAvatar(
      key: const ValueKey('send'),
      backgroundColor: Theme.of(context).colorScheme.primary,
      child: IconButton(icon: const Icon(Icons.send, color: Colors.white), onPressed: _handleSendText),
    );
  }

  Widget _buildMicButton() {
    return GestureDetector(
      onLongPressStart: _onLongPressStart,
      onLongPressMoveUpdate: _onLongPressMoveUpdate,
      onLongPressEnd: _onLongPressEnd,
      onLongPressCancel: _cancelRecording,
      child: ScaleTransition(
        scale: Tween(begin: 1.0, end: 1.2).animate(_micScaleController),
        child: CircleAvatar(
          key: const ValueKey('mic'),
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: const Icon(Icons.mic, color: Colors.white),
        ),
      ),
    );
  }
}

// Waveform Painter (Unchanged)
class WaveformPainter extends StatelessWidget {
  final double amplitude;
  final Color color;
  const WaveformPainter({super.key, required this.amplitude, this.color = Colors.blue});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _WaveformPainter(amplitude, color),
      size: Size.infinite,
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final double amplitude;
  final Color color;
  _WaveformPainter(this.amplitude, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final middleY = size.height / 2;
    final maxBarHeight = size.height / 2;
    const barWidth = 2.5;
    const barSpacing = 1.5;

    if (barWidth + barSpacing <= 0) return;
    final barCount = (size.width / (barWidth + barSpacing)).floor();
    if (barCount <= 0) return;

    for (int i = 0; i < barCount; i++) {
      final sineInput = (i / barCount * 2 * math.pi) + (amplitude * math.pi);
      final heightFactor = (math.sin(sineInput) + 1.2) / 2.2;
      final barHeight = (amplitude * maxBarHeight * heightFactor).clamp(2.0, maxBarHeight);
      final x = i * (barWidth + barSpacing);
      canvas.drawLine(Offset(x, middleY - barHeight), Offset(x, middleY + barHeight), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) => amplitude != oldDelegate.amplitude;
}