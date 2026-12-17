import 'package:flutter/material.dart';

import '../../music/taal.dart';
import '../practice_shared/tool_strings.dart';

/// Shows a bar or a taal cycle, one cell per beat, grouped by vibhag, with the
/// sam marked and the beat being heard lit.
class CycleView extends StatelessWidget {
  const CycleView({
    super.key,
    required this.cycle,
    required this.beat,
    this.showBols = true,
  });

  final RhythmCycle cycle;

  /// The beat sounding now (0-based), or -1.
  final int beat;
  final bool showBols;

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final starts = cycle.groupStarts;
    return Wrap(
      spacing: 14,
      runSpacing: 10,
      children: <Widget>[
        for (var g = 0; g < cycle.groups.length; g++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < cycle.groups[g]; i++)
                _Cell(
                  index: starts[g] + i,
                  cycle: cycle,
                  active: beat == starts[g] + i,
                  showBol: showBols && cycle.bols.isNotEmpty,
                  samLabel: t('sam'),
                  scheme: scheme,
                  textTheme: theme.textTheme,
                ),
            ],
          ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.index,
    required this.cycle,
    required this.active,
    required this.showBol,
    required this.samLabel,
    required this.scheme,
    required this.textTheme,
  });

  final int index;
  final RhythmCycle cycle;
  final bool active;
  final bool showBol;
  final String samLabel;
  final ColorScheme scheme;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final accent = cycle.accentOf(index);
    final marker = cycle.markerAt(index);
    final isSam = index == 0;
    final base = switch (accent) {
      BeatAccent.strong => scheme.primary,
      BeatAccent.medium => scheme.tertiary,
      BeatAccent.soft => scheme.outline,
      BeatAccent.normal => scheme.secondaryContainer,
    };
    final bg = active ? base : base.withValues(alpha: 0.18);
    final fg = active
        ? (accent == BeatAccent.normal
              ? scheme.onSecondaryContainer
              : scheme.onPrimary)
        : scheme.onSurface;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 60),
      width: 38,
      height: showBol ? 78 : 56,
      margin: const EdgeInsets.only(right: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isSam ? scheme.primary : Colors.transparent,
          width: 2,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            marker ?? '${index + 1}',
            style: textTheme.titleMedium?.copyWith(
              color: fg,
              fontWeight: marker != null ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          if (marker != null)
            Text(
              '${index + 1}',
              style: textTheme.labelSmall?.copyWith(
                color: fg.withValues(alpha: 0.7),
                fontSize: 9,
              ),
            ),
          if (showBol)
            Text(
              cycle.bolAt(index) ?? '',
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: textTheme.labelSmall?.copyWith(color: fg, fontSize: 9.5),
            ),
        ],
      ),
    );
  }
}
