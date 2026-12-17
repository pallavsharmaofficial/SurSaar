import 'package:flutter/material.dart';

import '../core/theme/app_palette.dart';

/// Text meant to be read from a metre away: a beat count, a chord name, the
/// cents off pitch. It scales down to fit, never wraps and never overflows.
class BigReadout extends StatelessWidget {
  const BigReadout(
    this.text, {
    super.key,
    this.size = 96,
    this.color,
    this.semanticsLabel,
  });

  final String text;

  /// Preferred size; shrinks to fit the space it is given.
  final double size;
  final Color? color;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      label: semanticsLabel ?? text,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            fontSize: size,
            fontWeight: FontWeight.w800,
            height: 1.05,
            color: color ?? palette.text,
          ),
        ),
      ),
    );
  }
}

/// The big round start/stop control. 88dp by default, three times a normal
/// icon button, so it can be hit without looking.
class TransportButton extends StatelessWidget {
  const TransportButton({
    super.key,
    required this.running,
    required this.onPressed,
    required this.startLabel,
    required this.stopLabel,
    this.size = 88,
  });

  final bool running;
  final VoidCallback? onPressed;
  final String startLabel;
  final String stopLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      button: true,
      label: running ? stopLabel : startLabel,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Material(
          color: running ? p.running : p.primary,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: Icon(
              running ? Icons.stop_rounded : Icons.play_arrow_rounded,
              size: size * 0.55,
              color: running ? p.onRunning : p.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
