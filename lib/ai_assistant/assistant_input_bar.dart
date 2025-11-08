// lib/ai_assistant/assistant_input_bar.dart
import 'package:flutter/material.dart';
import 'dart:math';
import 'voice_input_button.dart';

class AssistantInputBar extends StatefulWidget {
  final Future<void> Function(String text) onSendMessage;
  const AssistantInputBar({super.key, required this.onSendMessage});

  @override
  State<AssistantInputBar> createState() => _AssistantInputBarState();
}

class _AssistantInputBarState extends State<AssistantInputBar> {
  final TextEditingController _textController = TextEditingController();
  final GlobalKey<VoiceInputButtonState> _voiceButtonKey = GlobalKey();

  bool _showSendButton = false;
  VoiceInputState _voiceState = VoiceInputState.idle;
  double _voiceAmplitude = 0.0; // This will now be a value from 0.0 to 1.0 from the pulse animation

  @override
  void initState() {
    super.initState();
    _textController.addListener(() {
      final hasText = _textController.text.isNotEmpty;
      if (hasText != _showSendButton) {
        setState(() => _showSendButton = hasText);
      }
    });
  }

  void _handleSend() {
    if (_textController.text.trim().isEmpty) return;
    widget.onSendMessage(_textController.text.trim());
    _textController.clear();
    FocusScope.of(context).unfocus();
  }
  
  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  // THIS IS THE NEW WHATSAPP-STYLE VISUALIZER
  Widget _buildRecordingVisualizer() {
    return Row(
      children: List.generate(20, (index) {
        // Use a sine wave to make the bars appear more organic
        final barHeightFactor = (sin((index * pi * 0.2) + (_voiceAmplitude * pi)) + 1) / 2;
        final maxHeight = 24.0;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          height: (2 + _voiceAmplitude * maxHeight * barHeightFactor).clamp(2.0, maxHeight),
          width: 2.5,
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          decoration: BoxDecoration(
            color: _voiceState == VoiceInputState.locked ? Colors.red.withOpacity(0.8) : Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(99),
          ),
        );
      }),
    );
  }

  Widget _buildHoldingToLockView() {
    return Row(
      children: [
        const Text("Release to send, slide to lock"),
        const Spacer(),
        _buildRecordingVisualizer(),
        const SizedBox(width: 10),
        const Icon(Icons.arrow_upward, size: 20, color: Colors.grey),
      ],
    );
  }
  
  Widget _buildLockedRecordingView() {
     return Row(
      children: [
        IconButton(
          icon: Icon(Icons.delete, color: Colors.red[700]),
          onPressed: () => _voiceButtonKey.currentState?.cancel(),
        ),
        const SizedBox(width: 8),
        Expanded(child: _buildRecordingVisualizer()),
        // We revert to a manual send button for locked mode, as auto-send is already active
        IconButton(
          icon: Icon(Icons.send, color: Theme.of(context).colorScheme.primary, size: 28),
          onPressed: () => _voiceButtonKey.currentState?.stopAndSend(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        color: Theme.of(context).canvasColor,
        constraints: const BoxConstraints(minHeight: 60),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _buildInputContent(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
              child: _showSendButton
                  ? CircleAvatar(
                      key: const ValueKey('send'),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white),
                        onPressed: _handleSend,
                      ),
                    )
                  : VoiceInputButton(
                      key: _voiceButtonKey,
                      onFinalResult: widget.onSendMessage,
                      onStateChange: (state) => setState(() => _voiceState = state),
                      onAmplitudeChange: (amp) => setState(() => _voiceAmplitude = amp),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputContent() {
    switch (_voiceState) {
      case VoiceInputState.holding: return _buildHoldingToLockView();
      case VoiceInputState.locked: return _buildLockedRecordingView();
      case VoiceInputState.idle:
        return TextField(
          controller: _textController,
          decoration: const InputDecoration(
            hintText: "Ask or type command...",
            border: InputBorder.none,
          ),
        );
    }
  }
}