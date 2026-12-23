import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../audio/controllers/practice_tools.dart';
import '../../audio/synth/tanpura.dart';
import '../practice_shared/tool_strings.dart';
import '../practice_shared/widgets.dart';

/// A tanpura drone at any Sa. It keeps playing when this screen is closed.
class TanpuraScreen extends StatelessWidget {
  const TanpuraScreen({super.key, this.tools, this.showAppBar = true});

  final PracticeTools? tools;
  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    final tools = toolsOf(this.tools);
    final tp = tools.tanpura;
    final sa = tools.sa;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[tp, sa]),
      builder: (context, _) {
        final theme = Theme.of(context);
        final side = switch (tp.side) {
          SideString.pa => 'Pa',
          SideString.ma => 'Ma',
          SideString.ni => 'Ni',
        };
        return ToolPage(
          title: t('tanpura'),
          showAppBar: showAppBar,
          children: <Widget>[
            ToolCard(
              child: Column(
                children: <Widget>[
                  _Strings(running: tp.running, retuning: tp.rendering),
                  const SizedBox(height: 12),
                  RunButton(
                    running: tp.running,
                    onPressed: tp.toggle,
                    busy: tp.rendering && !tp.running,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 20,
                    child: Text(
                      tp.rendering && tp.running
                          ? t('tuningDrone')
                          : tp.running
                          ? '${t('sa')} ${sa.saLabel}'
                          : t('tanpuraHint'),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            ToolCard(
              title: t('sa'),
              trailing: SystemSwitch(sa: sa),
              child: SaPicker(sa: sa),
            ),
            ToolCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(t('sideString'), style: theme.textTheme.labelMedium),
                  const SizedBox(height: 6),
                  SegmentedButton<SideString>(
                    showSelectedIcon: false,
                    segments: <ButtonSegment<SideString>>[
                      ButtonSegment<SideString>(
                        value: SideString.pa,
                        label: Text(t('pancham')),
                      ),
                      ButtonSegment<SideString>(
                        value: SideString.ma,
                        label: Text(t('madhyam')),
                      ),
                      ButtonSegment<SideString>(
                        value: SideString.ni,
                        label: Text(t('nishad')),
                      ),
                    ],
                    selected: <SideString>{tp.side},
                    onSelectionChanged: (s) => tp.setSide(s.first),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t('stringsLabel', <String, Object>{'pa': side}),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  _LabeledSlider(
                    label: t('speed'),
                    left: t('slow'),
                    right: t('fast'),
                    value: tp.speed,
                    min: 0.5,
                    max: 2,
                    onChanged: tp.setSpeed,
                  ),
                  _LabeledSlider(
                    label: t('jawari'),
                    value: tp.jawari,
                    onChanged: tp.setJawari,
                  ),
                  _LabeledSlider(
                    label: t('volume'),
                    value: tp.volume,
                    onChanged: tp.setVolume,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                '${t('speakerTip')}\n${t('keepAwake')}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  const _LabeledSlider({
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.left,
    this.right,
  });

  final String label;
  final String? left;
  final String? right;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: <Widget>[
        SizedBox(
          width: 110,
          child: Text(label, style: theme.textTheme.labelLarge),
        ),
        if (left != null) Text(left!, style: theme.textTheme.bodySmall),
        Expanded(
          child: Slider(value: value, min: min, max: max, onChanged: onChanged),
        ),
        if (right != null) Text(right!, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// Four strings that gently shimmer while the drone plays.
class _Strings extends StatefulWidget {
  const _Strings({required this.running, required this.retuning});

  final bool running;
  final bool retuning;

  @override
  State<_Strings> createState() => _StringsState();
}

class _StringsState extends State<_Strings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void initState() {
    super.initState();
    if (widget.running) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant _Strings old) {
    super.didUpdateWidget(old);
    if (widget.running && !_c.isAnimating) _c.repeat();
    if (!widget.running && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 96,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          painter: _StringsPainter(
            phase: _c.value,
            active: widget.running,
            color: scheme.primary,
            idle: scheme.outlineVariant,
          ),
        ),
      ),
    );
  }
}

class _StringsPainter extends CustomPainter {
  _StringsPainter({
    required this.phase,
    required this.active,
    required this.color,
    required this.idle,
  });

  final double phase;
  final bool active;
  final Color color;
  final Color idle;

  @override
  void paint(Canvas canvas, Size size) {
    // The plucks land at these fractions of the cycle (see TanpuraSpec).
    for (var s = 0; s < 4; s++) {
      final y = size.height * (0.12 + 0.25 * s);
      var energy = 0.0;
      if (active) {
        var since = phase - TanpuraSpec.pluckAt[s];
        if (since < 0) since += 1;
        energy = math.exp(-since * 7);
      }
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x <= size.width; x += 4) {
        final shape = math.sin(math.pi * x / size.width);
        final wobble =
            math.sin(phase * math.pi * 2 * (24 + s * 6) + x / 18) *
            energy *
            7 *
            shape;
        path.lineTo(x, y + wobble);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 + (s == 3 ? 1.2 : 0.4)
          ..color = Color.lerp(idle, color, active ? 0.45 + 0.55 * energy : 0)!,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StringsPainter old) =>
      old.phase != phase || old.active != active;
}
