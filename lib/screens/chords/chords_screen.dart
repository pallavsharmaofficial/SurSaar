import 'package:flutter/material.dart';

import '../../audio/controllers/practice_tools.dart';
import '../../audio/music/sa.dart';
import '../../data/content/chord_library.dart';
import '../../models/chord_voicing.dart';
import '../../widgets/teacher/chord_diagram.dart';
import '../practice_shared/tool_strings.dart';
import '../practice_shared/widgets.dart';
import '../tuner/tunings.dart';
import 'capo.dart';
import 'chord_shapes.dart';
import 'fretboard_view.dart';

/// The chord library (diagrams, barre chords, shapes up the neck, hear them,
/// capo) and the fretboard, with notes named in Western or swara terms from
/// the shared Sa.
class ChordsScreen extends StatefulWidget {
  const ChordsScreen({
    super.key,
    this.tools,
    this.showAppBar = true,
    this.library,
    this.initialTab = 0,
  });

  final PracticeTools? tools;
  final bool showAppBar;

  /// The chord library to read open shapes from; loaded from the bundle when
  /// null.
  final ChordLibrary? library;
  final int initialTab;

  @override
  State<ChordsScreen> createState() => _ChordsScreenState();
}

class _ChordsScreenState extends State<ChordsScreen>
    with SingleTickerProviderStateMixin {
  late final PracticeTools _tools = toolsOf(widget.tools);
  late final TabController _tabs = TabController(
    length: 2,
    vsync: this,
    initialIndex: widget.initialTab,
  );
  ChordLibrary? _library;
  int _root = 0;
  ChordQuality _quality = ChordShapes.qualities.first;
  Tuning _tuning = Tunings.standard;
  FretboardHighlight _highlight = FretboardHighlight.all;
  final TextEditingController _capoInput = TextEditingController();

  @override
  void initState() {
    super.initState();
    _library = widget.library;
    if (_library == null) {
      ChordLibrary.loadFromAsset()
          .then((l) {
            if (mounted) setState(() => _library = l);
          })
          .catchError((Object _) {});
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _capoInput.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    final tabBar = TabBar(
      controller: _tabs,
      tabs: <Widget>[
        Tab(text: t('chords')),
        Tab(text: t('fretboard')),
      ],
    );
    final body = TabBarView(
      controller: _tabs,
      children: <Widget>[_chordTab(context), _fretboardTab(context)],
    );
    if (widget.showAppBar) {
      return Scaffold(
        appBar: AppBar(title: Text(t('chords')), bottom: tabBar),
        body: body,
      );
    }
    return Column(
      children: <Widget>[
        tabBar,
        Expanded(child: body),
      ],
    );
  }

  // ---- chords -----------------------------------------------------------

  Widget _chordTab(BuildContext context) {
    final t = ToolStrings.of(context);
    final theme = Theme.of(context);
    final sa = _tools.sa;
    return ListenableBuilder(
      listenable: sa,
      builder: (context, _) {
        final shapes = ChordShapes.shapesFor(
          _root,
          _quality,
          library: _library,
        );
        final name = ChordShapes.nameOf(_root, _quality);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: <Widget>[
                ToolCard(
                  title: t('root'),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      for (var r = 0; r < 12; r++)
                        ChoiceChip(
                          label: Text(ChordShapes.rootLabels[r]),
                          selected: _root == r,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => setState(() => _root = r),
                        ),
                    ],
                  ),
                ),
                ToolCard(
                  title: t('quality'),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      for (final q in ChordShapes.qualities)
                        ChoiceChip(
                          label: Text(q.name(t.hindi)),
                          selected: _quality == q,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => setState(() => _quality = q),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    name,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _tones(context),
                const SizedBox(height: 8),
                Text(t('shapes'), style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                SizedBox(
                  height: 300,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: shapes.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, i) =>
                        _ShapeCard(shape: shapes[i], tools: _tools),
                  ),
                ),
                const SizedBox(height: 12),
                _capoCard(context, name),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tones(BuildContext context) {
    final t = ToolStrings.of(context);
    final theme = Theme.of(context);
    final sa = _tools.sa;
    final tones = ChordShapes.tonesOf(_root, _quality).toList()
      ..sort(
        (a, b) => ((a - _root + 12) % 12).compareTo((b - _root + 12) % 12),
      );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Text('${t('chordTones')}:', style: theme.textTheme.labelMedium),
        const SizedBox(width: 8),
        Expanded(
          child: Wrap(
            spacing: 6,
            children: <Widget>[
              for (final pc in tones)
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    '${sa.label(60 + pc, hindi: t.hindi)}'
                    '  ·  ${sa.otherLabel(60 + pc, hindi: t.hindi)}',
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _capoCard(BuildContext context, String chordName) {
    final t = ToolStrings.of(context);
    final theme = Theme.of(context);
    final sa = _tools.sa;
    final sounds = Capo.soundingFor(chordName, sa.capo);
    final input = _capoInput.text
        .split(RegExp(r'[\s,]+'))
        .where((s) => s.isNotEmpty)
        .toList();
    final suggestion = input.isEmpty ? null : Capo.suggest(input).first;
    return ToolCard(
      title: t('capoHelper'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(t('capo'), style: theme.textTheme.labelLarge),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: sa.capo > 0 ? () => sa.setCapo(sa.capo - 1) : null,
              ),
              Text(
                sa.capo == 0
                    ? t('noCapo')
                    : t('capoFret', <String, Object>{'n': sa.capo}),
                style: theme.textTheme.titleMedium,
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: sa.capo < 12 ? () => sa.setCapo(sa.capo + 1) : null,
              ),
            ],
          ),
          if (sa.capo > 0)
            Text(
              t('capoSounds', <String, Object>{'n': sa.capo, 'c': sounds}),
              style: theme.textTheme.bodyMedium,
            ),
          const Divider(height: 24),
          Text(t('capoFinder'), style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          TextField(
            controller: _capoInput,
            decoration: InputDecoration(
              hintText: t('capoFinderHint'),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (suggestion != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              t(
                suggestion.fret == 0 ? 'capoNone' : 'capoBest',
                <String, Object>{
                  'n': suggestion.fret,
                  'shapes': suggestion.shapes.join('  '),
                },
              ),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => sa.setCapo(suggestion.fret),
              child: Text('${t('capo')} → ${suggestion.fret}'),
            ),
          ],
        ],
      ),
    );
  }

  // ---- fretboard --------------------------------------------------------

  Widget _fretboardTab(BuildContext context) {
    final t = ToolStrings.of(context);
    final theme = Theme.of(context);
    final sa = _tools.sa;
    return ListenableBuilder(
      listenable: sa,
      builder: (context, _) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: <Widget>[
                ToolCard(
                  title: t('notesAs'),
                  trailing: SystemSwitch(sa: sa),
                  child: SaPicker(sa: sa, showFine: false),
                ),
                ToolCard(
                  child: FretboardView(
                    sa: sa,
                    tuning: _tuning,
                    highlight: _highlight,
                    chordPitchClasses: ChordShapes.tonesOf(_root, _quality),
                    hindi: t.hindi,
                    onNote: (midi) => _tools.chords.playNote(midi),
                  ),
                ),
                Text(t('fretboardHint'), style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                ToolCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(t('showNotes'), style: theme.textTheme.labelMedium),
                      const SizedBox(height: 6),
                      SegmentedButton<FretboardHighlight>(
                        showSelectedIcon: false,
                        segments: <ButtonSegment<FretboardHighlight>>[
                          ButtonSegment<FretboardHighlight>(
                            value: FretboardHighlight.all,
                            label: Text(t('allNotes')),
                          ),
                          ButtonSegment<FretboardHighlight>(
                            value: FretboardHighlight.scale,
                            label: Text(t('scaleOnly')),
                          ),
                          ButtonSegment<FretboardHighlight>(
                            value: FretboardHighlight.chord,
                            label: Text(ChordShapes.nameOf(_root, _quality)),
                          ),
                        ],
                        selected: <FretboardHighlight>{_highlight},
                        onSelectionChanged: (s) =>
                            setState(() => _highlight = s.first),
                      ),
                      if (_highlight == FretboardHighlight.scale) ...<Widget>[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            for (final s in ScaleCatalog.ordered(sa.system))
                              ChoiceChip(
                                label: Text(t.hindi ? s.nameHi : s.nameEn),
                                selected: sa.scale.id == s.id,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => sa.setScale(s.id),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(t('tuning'), style: theme.textTheme.labelMedium),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          for (final tu in Tunings.all)
                            ChoiceChip(
                              label: Text(tu.name(t.hindi)),
                              selected: _tuning.id == tu.id,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) => setState(() => _tuning = tu),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ShapeCard extends StatelessWidget {
  const _ShapeCard({required this.shape, required this.tools});

  final ChordShape shape;
  final PracticeTools tools;

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    final theme = Theme.of(context);
    final v = shape.voicing;
    final shown = ChordVoicing(
      name: v.name,
      frets: v.frets,
      fingers: v.fingers,
      baseFret: v.baseFret,
      barres: v.barres,
    );
    final caption = shape.isOpen
        ? t('openShape')
        : shape.family == 'D'
        ? t('topFour', <String, Object>{'n': shape.position})
        : t('barreShape', <String, Object>{
            'fam': shape.family,
            'n': shape.position,
          });
    return Container(
      width: 190,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: <Widget>[
          ChordDiagram(
            voicing: shown,
            size: 130,
            showName: false,
            animate: false,
          ),
          const SizedBox(height: 6),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium,
          ),
          const Spacer(),
          FilledButton.tonalIcon(
            onPressed: () => tools.chords.strumChord(v.midiNotes),
            icon: const Icon(Icons.volume_up_rounded, size: 18),
            label: Text(t('hear')),
          ),
        ],
      ),
    );
  }
}
