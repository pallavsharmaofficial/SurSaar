import 'package:flutter/material.dart';

import '../../audio/controllers/practice_tools.dart';
import '../../music/music_context.dart';
import '../../music/taal.dart';
import '../practice_shared/tool_strings.dart';
import '../practice_shared/widgets.dart';
import 'cycle_view.dart';

/// Metronome with tap tempo, count-in, subdivisions, time signatures and
/// Indian taals. The controller it drives keeps running after this screen is
/// closed.
class MetronomeScreen extends StatelessWidget {
  const MetronomeScreen({super.key, this.tools, this.showAppBar = true});

  final PracticeTools? tools;
  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    final tools = toolsOf(this.tools);
    final m = tools.metronome;
    final classicalFirst = tools.sa.system == MusicSystem.classical;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[m, tools.sa]),
      builder: (context, _) {
        final theme = Theme.of(context);
        Widget meterGroup(String title, List<RhythmCycle> cycles) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 6),
              child: Text(title, style: theme.textTheme.labelMedium),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                for (final c in cycles)
                  ChoiceChip(
                    label: Text(
                      c.classical
                          ? '${c.nameOf(t.hindi)} (${c.beats})'
                          : c.nameEn,
                    ),
                    selected: m.meter.id == c.id,
                    onSelected: (_) => m.setMeter(c),
                  ),
              ],
            ),
          ],
        );

        final groups = <Widget>[
          meterGroup(t('timeSignatures'), Meters.all),
          meterGroup(t('taals'), Taals.all),
        ];
        if (classicalFirst) groups.insert(0, groups.removeLast());

        return ToolPage(
          title: t('metronome'),
          showAppBar: showAppBar,
          children: <Widget>[
            ToolCard(child: TempoControl(metronome: m)),
            Center(
              child: Column(
                children: <Widget>[
                  RunButton(running: m.running, onPressed: m.toggle, size: 88),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 22,
                    child: Text(
                      m.inCountIn
                          ? t('countingIn', <String, Object>{
                              'n': m.countInBeat,
                            })
                          : m.running && m.beat >= 0
                          ? t('beatOf', <String, Object>{
                              'a': m.beat + 1,
                              'b': m.meter.beats,
                            })
                          : '',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ToolCard(
              title: t('cycle'),
              child: CycleView(
                cycle: m.meter,
                beat: m.running && !m.inCountIn ? m.beat : -1,
              ),
            ),
            ToolCard(child: Column(children: groups)),
            ToolCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(t('subdivision'), style: theme.textTheme.labelMedium),
                  const SizedBox(height: 6),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: <ButtonSegment<int>>[
                      ButtonSegment<int>(value: 1, label: Text(t('subNone'))),
                      ButtonSegment<int>(
                        value: 2,
                        label: Text(t('subEighths')),
                      ),
                      ButtonSegment<int>(
                        value: 3,
                        label: Text(t('subTriplets')),
                      ),
                      ButtonSegment<int>(
                        value: 4,
                        label: Text(t('subSixteenths')),
                      ),
                    ],
                    selected: <int>{m.subdivision},
                    onSelectionChanged: (s) => m.setSubdivision(s.first),
                  ),
                  const SizedBox(height: 14),
                  Text(t('countIn'), style: theme.textTheme.labelMedium),
                  const SizedBox(height: 6),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: <ButtonSegment<int>>[
                      ButtonSegment<int>(value: 0, label: Text(t('off'))),
                      ButtonSegment<int>(value: 1, label: Text(t('oneBar'))),
                      ButtonSegment<int>(value: 2, label: Text(t('twoBars'))),
                    ],
                    selected: <int>{m.countInBars},
                    onSelectionChanged: (s) => m.setCountInBars(s.first),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(t('accents')),
                    value: m.accents,
                    onChanged: m.setAccents,
                  ),
                  Row(
                    children: <Widget>[
                      const Icon(Icons.volume_down_rounded),
                      Expanded(
                        child: Slider(value: m.volume, onChanged: m.setVolume),
                      ),
                      const Icon(Icons.volume_up_rounded),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                t('keepAwake'),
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

extension on RhythmCycle {
  String nameOf(bool hindi) => hindi ? nameHi : nameEn;
}
