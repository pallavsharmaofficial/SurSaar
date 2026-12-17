import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../models/user_settings.dart';
import '../../widgets/music_widgets.dart';
import '../../widgets/practice_strings.dart';
import 'practice_services.dart';

/// The one place Sa, the system, the look and the language are set. Opened
/// from the Sa chip in the top bar, and from Home.
class MusicSettingsSheet extends StatelessWidget {
  const MusicSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => const MusicSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.read<PracticeServices>().settings;
    final s = PracticeStrings.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final settings = controller.settings;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(s.yourMusic, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 20),
                Text(s.notesLead, style: theme.textTheme.labelMedium),
                const SizedBox(height: 6),
                SystemSwitch(
                  system: settings.musicSystem,
                  onChanged: (v) =>
                      controller.update((c) => c.copyWith(musicSystem: v)),
                ),
                const SizedBox(height: 6),
                Text(s.leadHint, style: theme.textTheme.bodySmall),
                const SizedBox(height: 24),
                Text(s.yourSa, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(s.saExplain, style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                SaPicker(
                  sa: settings.sa,
                  a4: settings.a4Hz,
                  onChanged: (sa) => controller.update(
                    (c) => c.copyWith(
                      saPitchClass: sa.pitchClass,
                      saOctave: sa.octave,
                      saChosen: true,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(s.instrument, style: theme.textTheme.labelMedium),
                const SizedBox(height: 6),
                SegmentedButton<Instrument>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<Instrument>>[
                    for (final i in Instrument.values)
                      ButtonSegment<Instrument>(
                        value: i,
                        label: Text(instrumentLabel(s, i)),
                      ),
                  ],
                  selected: <Instrument>{settings.instrument},
                  onSelectionChanged: (v) =>
                      controller.update((c) => c.copyWith(instrument: v.first)),
                ),
                const SizedBox(height: 20),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        s.a4Label,
                        style: theme.textTheme.labelMedium,
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: '${s.a4Label} -1',
                      onPressed: settings.a4Hz <= 415
                          ? null
                          : () => controller.update(
                              (c) => c.copyWith(a4Hz: c.a4Hz - 1),
                            ),
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    SizedBox(
                      width: 84,
                      child: Text(
                        '${settings.a4Hz.round()} Hz',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: '${s.a4Label} +1',
                      onPressed: settings.a4Hz >= 466
                          ? null
                          : () => controller.update(
                              (c) => c.copyWith(a4Hz: c.a4Hz + 1),
                            ),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(s.look, style: theme.textTheme.labelMedium),
                const SizedBox(height: 6),
                SegmentedButton<ThemeChoice>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<ThemeChoice>>[
                    ButtonSegment<ThemeChoice>(
                      value: ThemeChoice.dark,
                      label: Text(s.darkLook),
                    ),
                    ButtonSegment<ThemeChoice>(
                      value: ThemeChoice.stage,
                      label: Text(s.stageLook),
                    ),
                    if (AppTheme.lightSelectable)
                      ButtonSegment<ThemeChoice>(
                        value: ThemeChoice.light,
                        label: Text(s.lightLook),
                      ),
                  ],
                  selected: <ThemeChoice>{
                    if (settings.themeChoice == ThemeChoice.light &&
                        !AppTheme.lightSelectable)
                      ThemeChoice.dark
                    else
                      settings.themeChoice,
                  },
                  onSelectionChanged: (v) => controller.update(
                    (c) => c.copyWith(themeChoice: v.first),
                  ),
                ),
                const SizedBox(height: 6),
                Text(s.stageHint, style: theme.textTheme.bodySmall),
                const SizedBox(height: 20),
                Text(s.languageLabel, style: theme.textTheme.labelMedium),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<String>>[
                    ButtonSegment<String>(
                      value: 'system',
                      label: Text(s.languageAuto),
                    ),
                    const ButtonSegment<String>(
                      value: 'en',
                      label: Text('English'),
                    ),
                    const ButtonSegment<String>(
                      value: 'hi',
                      label: Text('हिन्दी'),
                    ),
                  ],
                  selected: <String>{settings.localeCode},
                  onSelectionChanged: (v) =>
                      controller.update((c) => c.copyWith(localeCode: v.first)),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: Text(s.done),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
