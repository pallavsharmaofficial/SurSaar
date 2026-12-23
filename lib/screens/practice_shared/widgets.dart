import 'package:flutter/material.dart';

import '../../audio/controllers/metronome_controller.dart';
import '../../audio/controllers/practice_tools.dart';
import '../../audio/controllers/sa_controller.dart';
import '../../audio/music/pitch_math.dart';
import '../../music/music_context.dart';
import 'tool_strings.dart';

/// Looks up the shared tools: the one handed to a screen (tests) or the
/// app-wide instance.
PracticeTools toolsOf(PracticeTools? given) => given ?? PracticeTools.instance;

/// A grouped block of controls.
class ToolCard extends StatelessWidget {
  const ToolCard({super.key, this.title, required this.child, this.trailing});

  final String? title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (title != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          title!,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// A page body: centred, scrollable, a comfortable width on a laptop.
class ToolPage extends StatelessWidget {
  const ToolPage({
    super.key,
    required this.title,
    required this.children,
    this.showAppBar = true,
    this.actions = const <Widget>[],
    this.maxWidth = 640,
  });

  final String title;
  final List<Widget> children;
  final bool showAppBar;
  final List<Widget> actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final body = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: children,
        ),
      ),
    );
    if (!showAppBar) return body;
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: body,
    );
  }
}

/// The big round start / stop button every transport tool uses.
class RunButton extends StatelessWidget {
  const RunButton({
    super.key,
    required this.running,
    required this.onPressed,
    this.busy = false,
    this.size = 84,
  });

  final bool running;
  final VoidCallback onPressed;
  final bool busy;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: running ? t('stop') : t('start'),
      child: SizedBox(
        width: size,
        height: size,
        child: FilledButton(
          onPressed: busy ? null : onPressed,
          style: FilledButton.styleFrom(
            shape: const CircleBorder(),
            padding: EdgeInsets.zero,
            backgroundColor: running ? scheme.error : scheme.primary,
            foregroundColor: running ? scheme.onError : scheme.onPrimary,
          ),
          child: busy
              ? SizedBox(
                  width: size / 3,
                  height: size / 3,
                  child: const CircularProgressIndicator(strokeWidth: 3),
                )
              : Icon(
                  running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  size: size * 0.5,
                ),
        ),
      ),
    );
  }
}

/// Western / swara switch, driven by the shared [SaController].
class SystemSwitch extends StatelessWidget {
  const SystemSwitch({super.key, required this.sa});

  final SaController sa;

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    return ListenableBuilder(
      listenable: sa,
      builder: (context, _) => SegmentedButton<MusicSystem>(
        showSelectedIcon: false,
        segments: <ButtonSegment<MusicSystem>>[
          ButtonSegment<MusicSystem>(
            value: MusicSystem.western,
            label: Text(t('western')),
          ),
          ButtonSegment<MusicSystem>(
            value: MusicSystem.classical,
            label: Text(t('swara')),
          ),
        ],
        selected: <MusicSystem>{sa.system},
        onSelectionChanged: (s) => sa.setSystem(s.first),
      ),
    );
  }
}

/// Picks Sa: any of the twelve notes, an octave, and a fine tune in cents.
///
/// This edits the same Sa as the shell's chip; whichever is touched, both and
/// the tanpura follow.
class SaPicker extends StatelessWidget {
  const SaPicker({super.key, required this.sa, this.showFine = true});

  final SaController sa;
  final bool showFine;

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: sa,
      builder: (context, _) {
        final current = sa.context.sa;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (var pc = 0; pc < 12; pc++)
                  ChoiceChip(
                    label: Text(PitchMath.sharpNames[pc]),
                    selected: current.pitchClass == pc,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) =>
                        sa.setSaNote(12 * (current.octave + 1) + pc),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Text(t('octave'), style: theme.textTheme.labelLarge),
                IconButton(
                  tooltip: '-',
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: current.octave > 2
                      ? () => sa.setSaNote(
                          12 * current.octave + current.pitchClass,
                        )
                      : null,
                ),
                Text('${current.octave}', style: theme.textTheme.titleMedium),
                IconButton(
                  tooltip: '+',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: current.octave < 5
                      ? () => sa.setSaNote(
                          12 * (current.octave + 2) + current.pitchClass,
                        )
                      : null,
                ),
                const Spacer(),
                Text(
                  '${sa.saLabel} · ${sa.saHz.toStringAsFixed(1)} Hz',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ],
            ),
            if (showFine)
              Row(
                children: <Widget>[
                  Text(t('fineTune'), style: theme.textTheme.labelLarge),
                  Expanded(
                    child: Slider(
                      min: -50,
                      max: 50,
                      divisions: 100,
                      value: sa.fineCents,
                      label: '${sa.fineCents.round()}¢',
                      onChanged: sa.setFineCents,
                    ),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// Tempo: big number, nudge buttons, slider and tap tempo, for the shared
/// metronome. Used by the metronome and the strumming patterns.
class TempoControl extends StatelessWidget {
  const TempoControl({super.key, required this.metronome});

  final MetronomeController metronome;

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: metronome,
      builder: (context, _) {
        final bpm = metronome.bpm;
        return Column(
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                IconButton.filledTonal(
                  tooltip: '-5',
                  onPressed: () => metronome.nudgeBpm(-5),
                  onLongPress: () => metronome.nudgeBpm(-1),
                  icon: const Icon(Icons.remove),
                ),
                const SizedBox(width: 12),
                Column(
                  children: <Widget>[
                    Text(
                      bpm.round().toString(),
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    Text(t('bpm'), style: theme.textTheme.labelLarge),
                  ],
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: '+5',
                  onPressed: () => metronome.nudgeBpm(5),
                  onLongPress: () => metronome.nudgeBpm(1),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            Slider(
              min: MetronomeController.minBpm,
              max: 240,
              value: bpm.clamp(MetronomeController.minBpm, 240),
              onChanged: (v) => metronome.setBpm(v.roundToDouble()),
            ),
            OutlinedButton.icon(
              onPressed: metronome.tap,
              icon: const Icon(Icons.touch_app_outlined),
              label: Text(t('tapTempo')),
            ),
          ],
        );
      },
    );
  }
}
