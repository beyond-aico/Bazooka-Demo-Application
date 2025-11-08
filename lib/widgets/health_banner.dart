import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/cart_model.dart';

/// Reactive Health ribbon (no polling):
/// - Does ONE initial ping if [initialPing] = true.
/// - Listens to [trigger] (ValueListenable) and re-pings when value changes.
/// - Shows OFFLINE persistently; shows OK only on recovery (for 2s) then hides.
class HealthBanner extends StatefulWidget {
  final bool initialPing;
  final ValueListenable<int>? trigger;

  const HealthBanner({
    super.key,
    this.initialPing = true,
    this.trigger,
  });

  @override
  State<HealthBanner> createState() => _HealthBannerState();
}

class _HealthBannerState extends State<HealthBanner> {
  bool? ok; // null = hidden/unknown, true = ok (brief), false = offline (sticky)
  Timer? okHideTimer;
  VoidCallback? _triggerSub;

  @override
  void initState() {
    super.initState();
    if (widget.initialPing) _check();
    // Listen to external trigger (e.g., when a friendly error appears)
    if (widget.trigger != null) {
      _triggerSub = () => _check();
      widget.trigger!.addListener(_triggerSub!);
    }
  }

  @override
  void didUpdateWidget(covariant HealthBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Rewire trigger if it changed
    if (oldWidget.trigger != widget.trigger) {
      if (oldWidget.trigger != null && _triggerSub != null) {
        oldWidget.trigger!.removeListener(_triggerSub!);
      }
      if (widget.trigger != null) {
        _triggerSub = () => _check();
        widget.trigger!.addListener(_triggerSub!);
      } else {
        _triggerSub = null;
      }
    }
  }

  @override
  void dispose() {
    if (widget.trigger != null && _triggerSub != null) {
      widget.trigger!.removeListener(_triggerSub!);
    }
    okHideTimer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    final api = context.read<CartModel>().apiService;
    final was = ok;
    final isOk = await api.health();
    if (!mounted) return;

    // If recovering from offline to ok, show briefly; otherwise hide when ok.
    if (isOk) {
      if (was == false) {
        setState(() => ok = true); // show OK once on recovery
        okHideTimer?.cancel();
        okHideTimer = Timer(const Duration(seconds: 2), () {
          if (mounted) setState(() => ok = null); // hide after brief OK
        });
      } else {
        // Healthy & quiet → hide
        setState(() => ok = null);
      }
    } else {
      // Offline → sticky visible
      okHideTimer?.cancel();
      setState(() => ok = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ok == null) return const SizedBox.shrink();

    final isOk = ok!;
    final color = isOk ? Colors.green : Colors.red;
    final text = isOk ? 'Backend: OK' : 'Backend: OFFLINE';

    return Material(
      color: color.withValues(alpha:.10),
      child: InkWell(
        onTap: _check, // manual recheck on tap
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(isOk ? Icons.check_circle : Icons.error, color: color),
              const SizedBox(width: 8),
              Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
              const Spacer(),
              const Icon(Icons.refresh),
            ],
          ),
        ),
      ),
    );
  }
}
