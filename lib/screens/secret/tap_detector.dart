import 'dart:async';

import 'package:flutter/material.dart';

class TapDetector extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final int requiredTaps;
  final Duration resetAfter;
  final VoidCallback onTriggered;

  const TapDetector({
    super.key,
    required this.child,
    required this.onTriggered,
    this.enabled = true,
    this.requiredTaps = 10,
    this.resetAfter = const Duration(milliseconds: 2500),
  });

  @override
  State<TapDetector> createState() => _TapDetectorState();
}

class _TapDetectorState extends State<TapDetector> {
  int _tapCount = 0;
  Timer? _resetTimer;
  bool _locked = false;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  void _handleTap() {
    if (!widget.enabled || _locked) {
      return;
    }

    _tapCount += 1;
    _resetTimer?.cancel();
    _resetTimer = Timer(widget.resetAfter, () {
      _tapCount = 0;
    });

    if (_tapCount >= widget.requiredTaps) {
      _tapCount = 0;
      _locked = true;
      widget.onTriggered();
      Future<void>.delayed(const Duration(milliseconds: 800), () {
        _locked = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: widget.child,
    );
  }
}
