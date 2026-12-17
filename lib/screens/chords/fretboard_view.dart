import 'package:flutter/material.dart';

import '../../audio/controllers/sa_controller.dart';
import '../tuner/tunings.dart';

/// Which notes to light on the neck.
enum FretboardHighlight { all, scale, chord }

/// The guitar neck with every note named: Western (C D E) or swara
/// (Sa Re Ga), measured from the shared Sa. Sa itself is marked in colour,
/// the chosen scale is lit, and the capo is drawn where it sits.
class FretboardView extends StatelessWidget {
  const FretboardView({
    super.key,
    required this.sa,
    required this.tuning,
    this.frets = 15,
    this.highlight = FretboardHighlight.all,
    this.chordPitchClasses = const <int>{},
    this.hindi = false,
    this.onNote,
  });

  final SaController sa;
  final Tuning tuning;
  final int frets;
  final FretboardHighlight highlight;
  final Set<int> chordPitchClasses;
  final bool hindi;

  /// Called with the sounding MIDI note when a dot is tapped.
  final ValueChanged<int>? onNote;

  static const double fretWidth = 50;
  static const double nutWidth = 44;
  static const double rowHeight = 36;
  static const double topPad = 24;

  /// MIDI note for string [s] (0 = lowest) at fret [f].
  int midiAt(int s, int f) => tuning.midi[s] + f;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textStyle = Theme.of(context).textTheme.labelSmall!;
    final width = nutWidth + frets * fretWidth + 8;
    final height = topPad + 6 * rowHeight + 8;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: onNote == null
            ? null
            : (d) {
                final p = d.localPosition;
                final row = ((p.dy - topPad) / rowHeight).floor();
                if (row < 0 || row > 5) return;
                final s = 5 - row;
                final f = p.dx < nutWidth
                    ? 0
                    : ((p.dx - nutWidth) / fretWidth).floor() + 1;
                if (f < 0 || f > frets || f < sa.capo) return;
                onNote!(midiAt(s, f));
              },
        child: CustomPaint(
          size: Size(width, height),
          painter: _NeckPainter(
            view: this,
            scheme: scheme,
            textStyle: textStyle,
            // A repaint key: everything the painting depends on.
            key: Object.hash(
              sa.sa.nearestMidi,
              sa.system,
              sa.capo,
              sa.scale.id,
              highlight,
              tuning.id,
              Object.hashAll(chordPitchClasses),
              hindi,
            ),
          ),
        ),
      ),
    );
  }
}

class _NeckPainter extends CustomPainter {
  _NeckPainter({
    required this.view,
    required this.scheme,
    required this.textStyle,
    required this.key,
  });

  final FretboardView view;
  final ColorScheme scheme;
  final TextStyle textStyle;
  final Object key;

  @override
  void paint(Canvas canvas, Size size) {
    const nut = FretboardView.nutWidth;
    const fw = FretboardView.fretWidth;
    const rh = FretboardView.rowHeight;
    const top = FretboardView.topPad;
    final sa = view.sa;
    final board = RRect.fromRectAndRadius(
      Rect.fromLTWH(nut, top, view.frets * fw, 6 * rh),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      board,
      Paint()..color = scheme.surfaceContainerHighest.withValues(alpha: 0.5),
    );

    // Fret numbers and inlays.
    for (var f = 1; f <= view.frets; f++) {
      final cx = nut + (f - 0.5) * fw;
      _text(canvas, '$f', Offset(cx, top - 12), scheme.onSurfaceVariant, 10);
      if (const <int>{3, 5, 7, 9, 15}.contains(f)) {
        canvas.drawCircle(
          Offset(cx, top + 3 * rh),
          5,
          Paint()..color = scheme.outlineVariant.withValues(alpha: 0.5),
        );
      } else if (f == 12) {
        for (final y in <double>[1.5, 4.5]) {
          canvas.drawCircle(
            Offset(cx, top + y * rh),
            5,
            Paint()..color = scheme.outlineVariant.withValues(alpha: 0.5),
          );
        }
      }
    }
    final fretPaint = Paint()
      ..color = scheme.outline.withValues(alpha: 0.6)
      ..strokeWidth = 1.5;
    for (var f = 0; f <= view.frets; f++) {
      final x = nut + f * fw;
      canvas.drawLine(
        Offset(x, top),
        Offset(x, top + 6 * rh),
        f == 0
            ? (Paint()
                ..color = scheme.onSurface
                ..strokeWidth = 4)
            : fretPaint,
      );
    }

    // Strings: high e on top.
    for (var row = 0; row < 6; row++) {
      final y = top + (row + 0.5) * rh;
      canvas.drawLine(
        Offset(nut - 12, y),
        Offset(nut + view.frets * fw, y),
        Paint()
          ..color = scheme.onSurfaceVariant.withValues(alpha: 0.7)
          ..strokeWidth = 0.8 + row * 0.35,
      );
    }

    // Notes.
    for (var row = 0; row < 6; row++) {
      final s = 5 - row;
      final y = top + (row + 0.5) * rh;
      for (var f = 0; f <= view.frets; f++) {
        final midi = view.midiAt(s, f);
        final lit = _lit(midi);
        final blocked = f < sa.capo;
        final isSa = sa.isSa(midi);
        if (!lit && !isSa && view.highlight != FretboardHighlight.all) continue;
        final cx = f == 0 ? nut - 22 : nut + (f - 0.5) * fw;
        final Color fill;
        final Color ink;
        if (isSa) {
          fill = scheme.primary;
          ink = scheme.onPrimary;
        } else if (lit) {
          fill = scheme.secondaryContainer;
          ink = scheme.onSecondaryContainer;
        } else {
          fill = scheme.surfaceContainerHighest;
          ink = scheme.onSurfaceVariant;
        }
        final alpha = blocked ? 0.25 : 1.0;
        canvas.drawCircle(
          Offset(cx, y),
          14,
          Paint()..color = fill.withValues(alpha: alpha),
        );
        _text(
          canvas,
          sa.label(midi, hindi: view.hindi),
          Offset(cx, y),
          ink.withValues(alpha: alpha),
          11,
          bold: isSa,
        );
      }
    }

    // The capo.
    if (sa.capo > 0 && sa.capo <= view.frets) {
      final x = nut + (sa.capo - 0.5) * fw;
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x - 12, top + 3 * rh),
          width: 12,
          height: 6 * rh + 10,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(r, Paint()..color = scheme.tertiary);
    }
  }

  bool _lit(int midi) => switch (view.highlight) {
    FretboardHighlight.all => true,
    FretboardHighlight.scale => view.sa.inScale(midi),
    FretboardHighlight.chord => view.chordPitchClasses.contains(midi % 12),
  };

  void _text(
    Canvas canvas,
    String text,
    Offset center,
    Color color,
    double size, {
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: textStyle.copyWith(
          color: color,
          fontSize: size,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: 34);
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _NeckPainter old) =>
      old.key != key || old.scheme != scheme;
}
