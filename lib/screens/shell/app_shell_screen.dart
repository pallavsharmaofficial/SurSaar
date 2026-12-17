import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sursaar/l10n/app_localizations.dart';

import '../../core/theme/app_palette.dart';
import '../../models/user_settings.dart';
import '../../music/music_context.dart';
import '../../music/practice_tool.dart';
import '../../widgets/music_widgets.dart';
import '../../widgets/practice_strings.dart';
import 'music_settings_sheet.dart';
import 'practice_dock.dart';
import 'practice_services.dart';
import 'settings_controller.dart';

/// How the shell arranges itself for a given window.
enum ShellLayout {
  /// Portrait phone: top bar, content, running strip, dock, tab bar.
  phone,

  /// Wide and tall (tablet, desktop, web): side rail, content, bottom dock.
  wide,

  /// Short and wide (a phone on its side): side rail with the mode controls,
  /// content, and the dock down the right edge. Vertical space is the scarce
  /// thing here, so nothing is stacked above or below the content.
  compact;

  static ShellLayout forSize(Size size) {
    if (size.height < 500) return ShellLayout.compact;
    if (size.width >= 720) return ShellLayout.wide;
    return ShellLayout.phone;
  }
}

/// The frame around every main screen: the four tabs, the Western/classical
/// switch, Sa, and the practice dock. Everything here is sized for a guitarist
/// with no free hand.
class AppShellScreen extends StatelessWidget {
  const AppShellScreen({super.key, required this.child});

  final Widget child;

  static const List<String> tabPaths = <String>[
    '/home',
    '/learn',
    '/progress',
    '/profile',
  ];

  /// Which tab a location belongs to, or null when it is a tool screen.
  static int? tabFor(String path) {
    for (var i = 0; i < tabPaths.length; i++) {
      if (path.startsWith(tabPaths[i])) return i;
    }
    if (path.startsWith('/song') ||
        path.startsWith('/library') ||
        path.startsWith('/search') ||
        path.startsWith('/import')) {
      return 0;
    }
    if (path.startsWith('/course') ||
        path.startsWith('/lesson') ||
        path.startsWith('/tutor')) {
      return 1;
    }
    return null;
  }

  /// The tool whose screen [path] is.
  static PracticeToolId? toolFor(String path) {
    for (final id in PracticeToolId.values) {
      if (path == id.route || path.startsWith('${id.route}/')) return id;
    }
    return null;
  }

  /// The slim top bar (system switch and Sa) shows on the tab roots and the
  /// tool screens, not on detail pages that have their own back button.
  static bool showsTopBar(String path) =>
      tabPaths.contains(path) || toolFor(path) != null;

  @override
  Widget build(BuildContext context) {
    final registry = context.read<PracticeServices>().tools;
    final controller = context.read<PracticeServices>().settings;
    final path = GoRouterState.of(context).uri.path;
    final tool = toolFor(path);
    final tab = tabFor(path);
    final topBar = showsTopBar(path);

    void openTool(PracticeToolId id) {
      if (toolFor(path) == id) return;
      context.go(id.route);
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final settings = controller.settings;
        return LayoutBuilder(
          builder: (context, constraints) {
            final layout = ShellLayout.forSize(
              Size(constraints.maxWidth, constraints.maxHeight),
            );
            final dockBelow = layout != ShellLayout.compact;
            final content = MediaQuery.removePadding(
              context: context,
              removeTop: topBar && layout != ShellLayout.compact,
              removeBottom: dockBelow,
              removeRight: !dockBelow,
              child: child,
            );
            final centre = Column(
              children: <Widget>[
                if (topBar && layout != ShellLayout.compact)
                  _TopBar(
                    settings: settings,
                    controller: controller,
                    showWordmark: constraints.maxWidth >= 480,
                  ),
                Expanded(child: _constrain(layout, content)),
                RunningStrip(
                  registry: registry,
                  system: settings.musicSystem,
                  onOpen: openTool,
                ),
              ],
            );
            final dock = PracticeDock(
              registry: registry,
              system: settings.musicSystem,
              selected: tool,
              onOpen: openTool,
              axis: dockBelow ? Axis.horizontal : Axis.vertical,
            );
            switch (layout) {
              case ShellLayout.phone:
                return Scaffold(
                  body: SafeArea(bottom: false, top: topBar, child: centre),
                  bottomNavigationBar: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      dock,
                      _BottomTabs(selected: tab),
                    ],
                  ),
                );
              case ShellLayout.wide:
                return Scaffold(
                  body: SafeArea(
                    bottom: false,
                    top: topBar,
                    child: Row(
                      children: <Widget>[
                        _SideTabs(selected: tab),
                        Expanded(
                          child: Column(
                            children: <Widget>[
                              Expanded(child: centre),
                              dock,
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              case ShellLayout.compact:
                return Scaffold(
                  body: Row(
                    children: <Widget>[
                      _SideTabs(
                        selected: tab,
                        modeControls: _ModeControls(
                          settings: settings,
                          controller: controller,
                        ),
                      ),
                      Expanded(child: centre),
                      SafeArea(left: false, child: dock),
                    ],
                  ),
                );
            }
          },
        );
      },
    );
  }

  Widget _constrain(ShellLayout layout, Widget content) {
    if (layout != ShellLayout.wide) return content;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: content,
      ),
    );
  }
}

List<(String, IconData, IconData)> _tabs(AppLocalizations l10n) =>
    <(String, IconData, IconData)>[
      (l10n.home, Icons.home_outlined, Icons.home_rounded),
      (l10n.learn, Icons.school_outlined, Icons.school_rounded),
      (l10n.progress, Icons.trending_up_rounded, Icons.trending_up_rounded),
      (l10n.profile, Icons.person_outline_rounded, Icons.person_rounded),
    ];

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.settings,
    required this.controller,
    required this.showWordmark,
  });

  final UserSettings settings;
  final SettingsController controller;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = Theme.of(context);
    return clampChromeText(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: p.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.music_note_rounded, color: p.onPrimary),
            ),
            if (showWordmark) ...<Widget>[
              const SizedBox(width: 10),
              Text(
                PracticeStrings.of(context).appName,
                style: theme.textTheme.titleLarge,
              ),
            ],
            const Spacer(),
            Flexible(
              flex: 3,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: SystemSwitch(
                  compact: true,
                  system: settings.musicSystem,
                  onChanged: (v) =>
                      controller.update((c) => c.copyWith(musicSystem: v)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SaChipButton(settings: settings),
          ],
        ),
      ),
    );
  }
}

/// The Sa chip: shows where Sa is and opens the music settings.
class SaChipButton extends StatelessWidget {
  const SaChipButton({super.key, required this.settings, this.compact = false});

  final UserSettings settings;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = PracticeStrings.of(context);
    final label = settings.musicSystem == MusicSystem.classical
        ? s.saChip(settings.sa.westernName)
        : settings.sa.westernName;
    return Semantics(
      button: true,
      label: '${s.openMusicSettings}: ${s.saChip(settings.sa.westernName)}',
      excludeSemantics: true,
      child: Material(
        color: p.raised,
        shape: StadiumBorder(side: BorderSide(color: p.accent, width: 1.5)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => MusicSettingsSheet.show(context),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: 48,
              minWidth: compact ? 64 : 48,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(Icons.tune_rounded, size: 18, color: p.accent),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: p.accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomTabs extends StatelessWidget {
  const _BottomTabs({required this.selected});

  final int? selected;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final tabs = _tabs(AppLocalizations.of(context)!);
    return clampChromeText(
      context,
      Material(
        color: p.background,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: p.divider)),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 60,
              child: Row(
                children: <Widget>[
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      child: _TabButton(
                        label: tabs[i].$1,
                        icon: selected == i ? tabs[i].$3 : tabs[i].$2,
                        selected: selected == i,
                        onTap: () => context.go(AppShellScreen.tabPaths[i]),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final fg = selected ? p.text : p.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? p.selected : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        icon,
                        size: 24,
                        color: selected ? p.onSelected : p.muted,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: fg,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Only the short landscape rail can run out of height and need to scroll.
Widget _maybeScroll({required bool scroll, required Widget child}) =>
    scroll ? SingleChildScrollView(child: child) : child;

class _SideTabs extends StatelessWidget {
  const _SideTabs({required this.selected, this.modeControls});

  final int? selected;
  final Widget? modeControls;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final tabs = _tabs(AppLocalizations.of(context)!);
    return clampChromeText(
      context,
      Material(
        color: p.background,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: p.divider)),
          ),
          child: SafeArea(
            right: false,
            child: SizedBox(
              width: 88,
              child: _maybeScroll(
                scroll: modeControls != null,
                child: Column(
                  children: <Widget>[
                    const SizedBox(height: 8),
                    for (var i = 0; i < tabs.length; i++)
                      SizedBox(
                        height: 56,
                        child: _TabButton(
                          label: tabs[i].$1,
                          icon: selected == i ? tabs[i].$3 : tabs[i].$2,
                          selected: selected == i,
                          onTap: () => context.go(AppShellScreen.tabPaths[i]),
                        ),
                      ),
                    if (modeControls != null) ...<Widget>[
                      Divider(color: p.divider),
                      modeControls!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// In landscape the top bar is gone; these two controls live in the side rail.
class _ModeControls extends StatelessWidget {
  const _ModeControls({required this.settings, required this.controller});

  final UserSettings settings;
  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = PracticeStrings.of(context);
    final classical = settings.musicSystem == MusicSystem.classical;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Column(
        children: <Widget>[
          Semantics(
            button: true,
            label: s.switchSystem,
            excludeSemantics: true,
            child: Material(
              color: p.selected,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => controller.update(
                  (c) => c.copyWith(
                    musicSystem: classical
                        ? MusicSystem.western
                        : MusicSystem.classical,
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 48,
                    minWidth: double.infinity,
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        classical ? 'सा रे ग' : 'C D E',
                        maxLines: 1,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: p.onSelected,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SaChipButton(settings: settings, compact: true),
        ],
      ),
    );
  }
}
