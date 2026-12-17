import 'package:flutter/material.dart';

import '../../audio/controllers/metronome_controller.dart';
import '../../audio/controllers/practice_tools.dart';
import '../../data/content/chord_library.dart';
import '../../models/strumming_pattern.dart';
import '../practice_shared/tool_strings.dart';
import '../practice_shared/widgets.dart';
import 'strum_presets.dart';

/// Strumming patterns you can hear: the pattern is played on the chords you
/// choose, over the click, with the down and up strokes shown against the
/// beat. It uses the same tempo as the metronome.
class PatternsScreen extends StatefulWidget {
  const PatternsScreen({
    super.key,
    this.tools,
    this.showAppBar = true,
    this.library,
  });

  final PracticeTools? tools;
  final bool showAppBar;
  final ChordLibrary? library;

  @override
  State<PatternsScreen> createState() => _PatternsScreenState();
}

class _PatternsScreenState extends State<PatternsScreen> {
  late final PracticeTools _tools = toolsOf(widget.tools);
  StrumPreset _preset = StrumPresets.byId('folk');
  List<String> _chords = Progressions.all.first.chords;
  final TextEditingController _input = TextEditingController();
  ChordLibrary? _library;
  String? _unknown;
  bool _click = true;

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
    _tools.sa.addListener(_onCapo);
  }

  @override
  void dispose() {
    _tools.sa.removeListener(_onCapo);
    _input.dispose();
    super.dispose();
  }

  int _lastCapo = 0;

  void _onCapo() {
    if (_tools.sa.capo != _lastCapo) {
      _lastCapo = _tools.sa.capo;
      if (_tools.metronome.running) _apply();
    }
  }

  /// The strum layer for the current choices; null while chords are unknown.
  StrumConfig? _config() {
    final lib = _library;
    if (lib == null) return null;
    final capo = _tools.sa.capo;
    final chords = <List<int>>[];
    for (final name in _chords) {
      final v = lib.voicingFor(name);
      if (v == null) {
        _unknown = name;
        return null;
      }
      chords.add(<int>[for (final n in v.midiNotes) n + capo]);
    }
    _unknown = null;
    if (chords.isEmpty) return null;
    return StrumConfig(pattern: _preset.pattern, chords: chords);
  }

  Future<void> _apply() async {
    final cfg = _config();
    if (cfg == null) {
      setState(() {});
      return;
    }
    await _tools.metronome.setStrum(cfg);
    _tools.metronome.setClickEnabled(_click);
    if (mounted) setState(() {});
  }

  Future<void> _toggle() async {
    final m = _tools.metronome;
    if (m.running) {
      m.stop();
      m.setClickEnabled(true);
      return;
    }
    await _apply();
    if (_config() != null) await m.start();
  }

  void _setChordsFromText(String text) {
    final parts = text
        .split(RegExp(r'[\s,]+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return;
    setState(() => _chords = parts);
    if (_tools.metronome.running) _apply();
  }

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings.of(context);
    final theme = Theme.of(context);
    final m = _tools.metronome;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[m, _tools.sa]),
      builder: (context, _) {
        final playing = m.running && m.strum != null;
        _config(); // refresh _unknown
        return ToolPage(
          title: t('patterns'),
          showAppBar: widget.showAppBar,
          children: <Widget>[
            ToolCard(
              child: Column(
                children: <Widget>[
                  _PatternGrid(
                    pattern: _preset.pattern,
                    slot: playing && !m.inCountIn
                        ? m.slot % _preset.pattern.slots.length
                        : -1,
                  ),
                  const SizedBox(height: 14),
                  _ChordStrip(
                    chords: _chords,
                    current: playing && !m.inCountIn
                        ? m.bar % _chords.length
                        : -1,
                  ),
                  const SizedBox(height: 14),
                  RunButton(running: m.running, onPressed: _toggle),
                  if (_unknown != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        t('unknownChord', <String, Object>{'c': _unknown!}),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                ],
              ),
            ),
            ToolCard(
              title: t('tempo'),
              child: TempoControl(metronome: m),
            ),
            ToolCard(
              title: t('pattern'),
              child: Column(
                children: <Widget>[
                  for (final p in StrumPresets.all)
                    _PresetTile(
                      preset: p,
                      selected: p.id == _preset.id,
                      hindi: t.hindi,
                      onTap: () {
                        setState(() => _preset = p);
                        if (m.running) _apply();
                      },
                    ),
                ],
              ),
            ),
            ToolCard(
              title: t('progression'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      for (final p in Progressions.all)
                        ChoiceChip(
                          label: Text(p.name(t.hindi)),
                          selected: _chords.join(' ') == p.chords.join(' '),
                          onSelected: (_) {
                            _input.clear();
                            setState(() => _chords = p.chords);
                            if (m.running) _apply();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _input,
                    decoration: InputDecoration(
                      hintText: t('typeChords'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: _setChordsFromText,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(t('clickToo')),
                    value: _click,
                    onChanged: (v) {
                      setState(() => _click = v);
                      m.setClickEnabled(v);
                    },
                  ),
                  Row(
                    children: <Widget>[
                      Text(t('capo'), style: theme.textTheme.labelLarge),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: _tools.sa.capo > 0
                            ? () => _tools.sa.setCapo(_tools.sa.capo - 1)
                            : null,
                      ),
                      Text(
                        _tools.sa.capo == 0
                            ? t('noCapo')
                            : t('capoFret', <String, Object>{
                                'n': _tools.sa.capo,
                              }),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: _tools.sa.capo < 12
                            ? () => _tools.sa.setCapo(_tools.sa.capo + 1)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PresetTile extends StatelessWidget {
  const _PresetTile({
    required this.preset,
    required this.selected,
    required this.hindi,
    required this.onTap,
  });

  final StrumPreset preset;
  final bool selected;
  final bool hindi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = ToolStrings(hindi);
    final theme = Theme.of(context);
    final level = switch (preset.level) {
      1 => t('easy'),
      2 => t('medium'),
      _ => t('harder'),
    };
    final arrows = preset.pattern.slots.map(StrummingPattern.arrow).join(' ');
    return ListTile(
      dense: true,
      selected: selected,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      selectedTileColor: theme.colorScheme.primaryContainer.withValues(
        alpha: 0.5,
      ),
      title: Text(preset.name(hindi)),
      subtitle: Text(
        arrows,
        style: theme.textTheme.bodyMedium?.copyWith(letterSpacing: 2),
      ),
      trailing: Text(level, style: theme.textTheme.labelSmall),
      onTap: onTap,
    );
  }
}

/// The strokes of the pattern laid out against the beat: `1 & 2 & ...` over
/// arrows, with the stroke being heard lit.
class _PatternGrid extends StatelessWidget {
  const _PatternGrid({required this.pattern, required this.slot});

  final StrummingPattern pattern;
  final int slot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final per = pattern.slotsPerBar;
    return Column(
      children: <Widget>[
        for (var bar = 0; bar < pattern.bars; bar++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: <Widget>[
                for (var i = 0; i < per; i++)
                  Expanded(
                    child: _SlotCell(
                      label: i.isEven ? '${i ~/ 2 + 1}' : '&',
                      stroke: pattern.slots[bar * per + i],
                      active: slot == bar * per + i,
                      onBeat: i.isEven,
                      scheme: scheme,
                      textTheme: theme.textTheme,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SlotCell extends StatelessWidget {
  const _SlotCell({
    required this.label,
    required this.stroke,
    required this.active,
    required this.onBeat,
    required this.scheme,
    required this.textTheme,
  });

  final String label;
  final StrokeType stroke;
  final bool active;
  final bool onBeat;
  final ColorScheme scheme;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final sounding = stroke != StrokeType.rest;
    final bg = active
        ? scheme.primary
        : sounding
        ? scheme.primaryContainer.withValues(alpha: 0.6)
        : scheme.surfaceContainerHighest.withValues(alpha: 0.35);
    final fg = active ? scheme.onPrimary : scheme.onSurface;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 60),
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: <Widget>[
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: fg.withValues(alpha: onBeat ? 0.9 : 0.55),
              fontWeight: onBeat ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sounding ? StrummingPattern.arrow(stroke) : '',
            style: textTheme.titleMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChordStrip extends StatelessWidget {
  const _ChordStrip({required this.chords, required this.current});

  final List<String> chords;
  final int current;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (var i = 0; i < chords.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: i == current
                  ? scheme.primary
                  : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              chords[i],
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: i == current ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
          ),
      ],
    );
  }
}
