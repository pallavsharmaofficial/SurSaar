import 'package:flutter/material.dart';

import '../core/theme/app_palette.dart';
import '../models/user_settings.dart';
import '../music/music_context.dart';
import '../music/pitch.dart';
import '../music/sa_setting.dart';
import 'practice_strings.dart';

/// A note with both of its names, the leading one large.
class NotePill extends StatelessWidget {
  const NotePill({super.key, required this.name, this.highlight = false});

  final NoteName name;

  /// Draws it as the tonic (Sa).
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = Theme.of(context);
    final bg = highlight ? p.selected : p.raised;
    final fg = highlight ? p.onSelected : p.text;
    return Semantics(
      label: '${name.western}, ${name.swara}',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: highlight ? p.accent : p.divider),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              name.primary,
              style: theme.textTheme.titleLarge?.copyWith(color: fg),
            ),
            Text(
              name.secondary,
              style: theme.textTheme.bodySmall?.copyWith(
                color: highlight ? p.onSelected : p.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two big choices: Western or classical. [compact] shows language-neutral
/// glyphs (`C D E` and `सा रे ग`) so it fits a top bar at any text size.
class SystemSwitch extends StatelessWidget {
  const SystemSwitch({
    super.key,
    required this.system,
    required this.onChanged,
    this.compact = false,
  });

  final MusicSystem system;
  final ValueChanged<MusicSystem> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = PracticeStrings.of(context);
    final p = AppPalette.of(context);
    Widget option(MusicSystem value, String title, String? sub, String glyph) {
      final selected = system == value;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: title,
          excludeSemantics: true,
          child: Material(
            color: selected ? p.selected : Colors.transparent,
            borderRadius: BorderRadius.circular(compact ? 12 : 16),
            child: InkWell(
              borderRadius: BorderRadius.circular(compact ? 12 : 16),
              onTap: () => onChanged(value),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: compact ? 48 : 64),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 6 : 12,
                    vertical: compact ? 4 : 8,
                  ),
                  child: Center(
                    child: compact
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              glyph,
                              maxLines: 1,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: selected ? p.onSelected : p.text,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                  ),
                            ),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: selected ? p.onSelected : p.text,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              Text(
                                sub ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: selected ? p.onSelected : p.muted,
                                    ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.raised,
        borderRadius: BorderRadius.circular(compact ? 15 : 19),
        border: Border.all(color: p.outline),
      ),
      child: Row(
        children: <Widget>[
          option(MusicSystem.western, s.western, s.westernSub, 'C D E'),
          const SizedBox(width: 3),
          option(MusicSystem.classical, s.classical, s.classicalSub, 'सा रे ग'),
        ],
      ),
    );
  }
}

/// Picks Sa: twelve pitch chips, a semitone nudge, and the voice range.
class SaPicker extends StatelessWidget {
  const SaPicker({
    super.key,
    required this.sa,
    required this.a4,
    required this.onChanged,
  });

  final SaSetting sa;
  final double a4;
  final ValueChanged<SaSetting> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = PracticeStrings.of(context);
    final p = AppPalette.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (var pc = 0; pc < 12; pc++)
              _SaChip(
                label: Pitch.name(pc),
                selected: pc == sa.pitchClass,
                semantics: s.pickSaName(Pitch.name(pc)),
                onTap: () => onChanged(sa.copyWith(pitchClass: pc)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            IconButton.filledTonal(
              tooltip: s.saDown,
              onPressed: () => onChanged(sa.shifted(-1)),
              icon: const Icon(Icons.remove_rounded),
              style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  s.saValue(sa.westernName, sa.hz(a4: a4).round()),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: p.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            IconButton.filledTonal(
              tooltip: s.saUp,
              onPressed: () => onChanged(sa.shifted(1)),
              icon: const Icon(Icons.add_rounded),
              style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(s.octaveLabel, style: theme.textTheme.labelMedium),
        const SizedBox(height: 6),
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: <ButtonSegment<int>>[
            ButtonSegment<int>(value: 2, label: Text(s.octaveLow)),
            ButtonSegment<int>(value: 3, label: Text(s.octaveMid)),
            ButtonSegment<int>(value: 4, label: Text(s.octaveHigh)),
          ],
          selected: <int>{sa.octave.clamp(2, 4)},
          onSelectionChanged: (v) => onChanged(sa.copyWith(octave: v.first)),
        ),
      ],
    );
  }
}

class _SaChip extends StatelessWidget {
  const _SaChip({
    required this.label,
    required this.selected,
    required this.semantics,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: semantics,
      excludeSemantics: true,
      child: SizedBox(
        width: 56,
        height: 56,
        child: Material(
          color: selected ? p.primary : p.raised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: selected ? p.primary : p.outline),
          ),
          child: InkWell(
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onTap: onTap,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: selected ? p.onPrimary : p.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Labels for the instrument choice, shared by onboarding and settings.
String instrumentLabel(PracticeStrings s, Instrument i) {
  switch (i) {
    case Instrument.guitar:
      return s.guitar;
    case Instrument.voice:
      return s.voice;
    case Instrument.both:
      return s.both;
  }
}
