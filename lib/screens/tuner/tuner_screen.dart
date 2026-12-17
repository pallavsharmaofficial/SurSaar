import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../audio/controllers/practice_tools.dart';
import '../../teacher/services/audio_capture_service.dart';
import '../practice_shared/tool_strings.dart';
import '../practice_shared/widgets.dart';
import 'tuner_controller.dart';
import 'tuner_engine.dart';
import 'tunings.dart';

const Color _green = Color(0xFF22C55E);
const Color _amber = Color(0xFFF59E0B);
const Color _red = Color(0xFFEF4444);

/// A tuner that listens: guitar tunings (standard, drop D, open G, half step
/// down and more) and a chromatic mode, with the note, the cents off and the
/// string it thinks you are on.
class TunerScreen extends StatefulWidget {
  const TunerScreen({
    super.key,
    this.audioService,
    this.tools,
    this.controller,
    this.showAppBar = true,
  });

  /// A microphone to use instead of the platform one (tests, screenshots).
  final AudioCaptureService? audioService;
  final PracticeTools? tools;

  /// A controller owned by someone else (a dock). When given, the screen
  /// neither starts nor disposes it.
  final TunerController? controller;
  final bool showAppBar;

  @override
  State<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends State<TunerScreen> {
  late final TunerController _c =
      widget.controller ??
      TunerController(
        audio: widget.audioService,
        tools: widget.tools ?? PracticeTools.instance,
      );

  @override
  void dispose() {
    if (widget.controller == null) {
      _c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final r = _c.reading;
        final tuning = _c.tuning;
        return ToolPage(
          title: t('tuner'),
          showAppBar: widget.showAppBar,
          maxWidth: 560,
          children: <Widget>[
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(t('chromatic')),
                      selected: tuning == null,
                      onSelected: (_) => _c.setTuning(null),
                    ),
                  ),
                  for (final tu in Tunings.all)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(tu.name(t.hindi)),
                        selected: tuning?.id == tu.id,
                        onSelected: (_) => _c.setTuning(tu),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t('listeningTip'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            _Gauge(reading: r, listening: _c.listening, strings: t),
            const SizedBox(height: 16),
            if (!_c.listening)
              FilledButton.icon(
                onPressed: _c.starting ? null : _c.start,
                icon: const Icon(Icons.mic_rounded),
                label: Text(t('startListening')),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: _c.stop,
                icon: const Icon(Icons.mic_off_rounded),
                label: Text(t('stopListening')),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                ),
              ),
            if (_c.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${t('micDenied')}\n${_c.error}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: _amber),
                ),
              ),
            const SizedBox(height: 18),
            if (tuning != null) _StringRow(controller: _c, tuning: tuning),
            if (tuning != null) const SizedBox(height: 6),
            if (tuning != null)
              Text(
                t('tapString'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            const SizedBox(height: 18),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(t('a4'), style: theme.textTheme.labelLarge),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => _c.setA4(_c.a4 - 1),
                ),
                Text('${_c.a4.round()} Hz', style: theme.textTheme.titleMedium),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => _c.setA4(_c.a4 + 1),
                ),
              ],
            ),
            Text(
              t('keepAwake'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}

class _StringRow extends StatelessWidget {
  const _StringRow({required this.controller, required this.tuning});

  final TunerController controller;
  final Tuning tuning;

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    final r = controller.reading;
    final names = tuning.stringLabels;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        ChoiceChip(
          label: Text(t('autoString')),
          selected: controller.lockedString == null,
          onSelected: (_) => controller.lock(null),
        ),
        for (var s = 0; s < names.length; s++)
          Builder(
            builder: (context) {
              final locked = controller.lockedString == s;
              final heard =
                  controller.lockedString == null &&
                  r != null &&
                  r.stringIndex == s;
              final done = controller.tunedStrings.contains(s);
              return Semantics(
                button: true,
                label:
                    '${t('stringN', <String, Object>{'n': 6 - s})} ${names[s]}',
                child: ChoiceChip(
                  avatar: done
                      ? const Icon(Icons.check_circle, color: _green, size: 18)
                      : null,
                  label: Text(
                    names[s],
                    style: TextStyle(
                      fontWeight: heard || locked
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                  selected: locked || heard,
                  selectedColor: scheme.primaryContainer,
                  onSelected: (_) {
                    controller.lock(s);
                    controller.playReference(s);
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}

class _Gauge extends StatelessWidget {
  const _Gauge({
    required this.reading,
    required this.listening,
    required this.strings,
  });

  final TunerReading? reading;
  final bool listening;
  final ToolStrings strings;

  @override
  Widget build(BuildContext context) {
    final t = strings;
    final theme = Theme.of(context);
    final r = reading;
    final cents = r?.cents ?? 0;
    final dim = r == null || r.holding;
    final color = r == null
        ? theme.colorScheme.outline
        : r.inTune
        ? _green
        : cents.abs() <= 20
        ? _amber
        : _red;
    final status = r == null
        ? (listening ? t('pluckAString') : '')
        : r.inTune
        ? t('tuned')
        : r.isFlat
        ? t('tuneUp')
        : t('tuneDown');
    final icon = r == null
        ? null
        : r.inTune
        ? Icons.check_rounded
        : r.isFlat
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;
    return Column(
      children: <Widget>[
        AspectRatio(
          aspectRatio: 1.7,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: cents.clamp(-50, 50).toDouble()),
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            builder: (context, value, _) => CustomPaint(
              painter: _GaugePainter(
                cents: value,
                active: r != null,
                color: color.withValues(alpha: dim && r != null ? 0.5 : 1),
                track: theme.colorScheme.outlineVariant,
                tick: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 64,
          child: Text(
            r == null ? '–' : '${r.noteName}${r.octave}',
            style: theme.textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: dim && r != null
                  ? theme.colorScheme.onSurface.withValues(alpha: 0.5)
                  : null,
            ),
          ),
        ),
        SizedBox(
          height: 20,
          child: Text(
            r == null
                ? ''
                : '${r.hz.toStringAsFixed(1)} Hz · '
                      '${cents >= 0 ? '+' : ''}${cents.round()}¢'
                      '${r.harmonicShift != 0 ? ' · ${t('heardOctave')}' : ''}',
            style: theme.textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: r == null ? 0.08 : 0.2),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: color.withValues(alpha: 0.7)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, color: color),
                const SizedBox(width: 6),
              ],
              Text(
                status.isEmpty ? ' ' : status,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: r == null ? theme.colorScheme.onSurfaceVariant : color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.cents,
    required this.active,
    required this.color,
    required this.track,
    required this.tick,
  });

  final double cents;
  final bool active;
  final Color color;
  final Color track;
  final Color tick;

  static const double _sweep = math.pi * 2 / 3;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.95);
    final radius = math.min(size.width / 2, size.height) * 0.88;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final start = -math.pi / 2 - _sweep / 2;

    canvas.drawArc(
      rect,
      start,
      _sweep,
      false,
      Paint()
        ..color = track.withValues(alpha: 0.5)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    final zone = _sweep * (6 / 100);
    canvas.drawArc(
      rect,
      -math.pi / 2 - zone / 2,
      zone,
      false,
      Paint()
        ..color = _green.withValues(alpha: 0.7)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke,
    );
    for (var c = -50; c <= 50; c += 10) {
      final angle = -math.pi / 2 + _sweep * c / 100;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * (radius - 20),
        center + direction * (radius - (c == 0 ? 38 : 28)),
        Paint()
          ..color = tick.withValues(alpha: 0.6)
          ..strokeWidth = c == 0 ? 3 : 1.5,
      );
    }
    if (!active) return;
    final angle = -math.pi / 2 + _sweep * cents.clamp(-50, 50) / 100;
    final tip =
        center + Offset(math.cos(angle), math.sin(angle)) * (radius - 6);
    canvas.drawLine(
      center,
      tip,
      Paint()
        ..color = color
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(center, 9, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) =>
      old.cents != cents || old.active != active || old.color != color;
}
