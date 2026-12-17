import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_palette.dart';
import '../../models/user_settings.dart';
import '../../music/music_context.dart';
import '../../music/sa_setting.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/music_widgets.dart';
import '../../widgets/practice_strings.dart';
import '../shell/practice_services.dart';

/// Three questions, one screen each: what you play, which music you lean
/// towards, and where your Sa is. Nothing here is permanent; every answer can
/// be changed later from the Sa chip.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  static const int steps = 3;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  Instrument _instrument = Instrument.guitar;
  MusicSystem _system = MusicSystem.western;
  SaSetting _sa = SaSetting.standard;

  Future<void> _finish({required bool answered}) async {
    final controller = context.read<PracticeServices>().settings;
    await controller.update(
      (c) => answered
          ? c.copyWith(
              onboardingSeen: true,
              instrument: _instrument,
              musicSystem: _system,
              saPitchClass: _sa.pitchClass,
              saOctave: _sa.octave,
              saChosen: true,
            )
          : c.copyWith(onboardingSeen: true),
    );
    if (!mounted) return;
    popOrGoHome(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = PracticeStrings.of(context);
    final theme = Theme.of(context);
    final p = AppPalette.of(context);
    final last = _step == OnboardingScreen.steps - 1;
    final title = <String>[s.q1Title, s.q2Title, s.q3Title][_step];
    final body = <String>[s.q1Body, s.q2Body, s.q3Body][_step];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      s.stepOf(_step + 1, OnboardingScreen.steps),
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _finish(answered: false),
                    child: Text(s.skip),
                  ),
                ],
              ),
            ),
            LinearProgressIndicator(
              value: (_step + 1) / OnboardingScreen.steps,
              minHeight: 4,
              color: p.primary,
              backgroundColor: p.raised,
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(title, style: theme.textTheme.headlineSmall),
                        const SizedBox(height: 8),
                        Text(body, style: theme.textTheme.bodyMedium),
                        const SizedBox(height: 24),
                        _stepBody(s),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Row(
                    children: <Widget>[
                      if (_step > 0) ...<Widget>[
                        OutlinedButton(
                          onPressed: () => setState(() => _step--),
                          child: Text(s.back),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: last
                              ? () => _finish(answered: true)
                              : () => setState(() => _step++),
                          child: Text(last ? s.finish : s.next),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepBody(PracticeStrings s) {
    switch (_step) {
      case 0:
        return Column(
          children: <Widget>[
            for (final i in Instrument.values) ...<Widget>[
              _ChoiceCard(
                icon: switch (i) {
                  Instrument.guitar => Icons.music_note_rounded,
                  Instrument.voice => Icons.mic_rounded,
                  Instrument.both => Icons.queue_music_rounded,
                },
                title: instrumentLabel(s, i),
                selected: _instrument == i,
                onTap: () => setState(() => _instrument = i),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      case 1:
        return Column(
          children: <Widget>[
            _ChoiceCard(
              icon: Icons.piano_rounded,
              title: s.western,
              subtitle: s.westernSub,
              selected: _system == MusicSystem.western,
              onTap: () => setState(() => _system = MusicSystem.western),
            ),
            const SizedBox(height: 10),
            _ChoiceCard(
              icon: Icons.self_improvement_rounded,
              title: s.classical,
              subtitle: s.classicalSub,
              selected: _system == MusicSystem.classical,
              onTap: () => setState(() => _system = MusicSystem.classical),
            ),
          ],
        );
      default:
        return SaPicker(
          sa: _sa,
          a4: 440,
          onChanged: (sa) => setState(() => _sa = sa),
        );
    }
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = Theme.of(context);
    final fg = selected ? p.onSelected : p.text;
    return Semantics(
      button: true,
      selected: selected,
      label: subtitle == null ? title : '$title, $subtitle',
      excludeSemantics: true,
      child: Material(
        color: selected ? p.selected : p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? p.accent : p.outline,
            width: selected ? 2.4 : 1.2,
          ),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: <Widget>[
                  Icon(
                    icon,
                    size: 32,
                    color: selected ? p.onSelected : p.accent,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: fg,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: selected ? p.onSelected : p.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle_rounded, color: p.onSelected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
