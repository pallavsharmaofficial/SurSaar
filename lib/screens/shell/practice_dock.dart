import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../music/music_context.dart';
import '../../music/practice_tool.dart';
import '../../widgets/practice_strings.dart';

/// Icons for the five tools.
IconData toolIcon(PracticeToolId id) {
  switch (id) {
    case PracticeToolId.tuner:
      return Icons.tune_rounded;
    case PracticeToolId.metronome:
      return Icons.timer_outlined;
    case PracticeToolId.tanpura:
      return Icons.graphic_eq_rounded;
    case PracticeToolId.chords:
      return Icons.grid_view_rounded;
    case PracticeToolId.patterns:
      return Icons.swap_vert_rounded;
  }
}

/// Chrome (dock, strip, top bar) scales text up to 1.3x. Past that a bar of
/// five buttons cannot hold its labels on a phone; the content of each tool
/// screen still follows the full system text size.
Widget clampChromeText(BuildContext context, Widget child) =>
    MediaQuery.withClampedTextScaling(
      minScaleFactor: 1,
      maxScaleFactor: 1.3,
      child: child,
    );

/// The practice dock: tuner, metronome, tanpura, chords and patterns, one tap
/// each, on every screen.
///
/// Transport tools (metronome, tanpura) start and stop in place; the others
/// open their screen. While a transport tool runs its button turns green and
/// [RunningStrip] shows its status with a stop button, so you never need to
/// navigate to silence it.
class PracticeDock extends StatelessWidget {
  const PracticeDock({
    super.key,
    required this.registry,
    required this.system,
    required this.onOpen,
    this.selected,
    this.axis = Axis.horizontal,
  });

  final PracticeToolRegistry registry;
  final MusicSystem system;

  /// Opens a tool's screen.
  final ValueChanged<PracticeToolId> onOpen;

  /// The tool whose screen is showing, if any.
  final PracticeToolId? selected;

  /// Horizontal along the bottom, or vertical down the right edge in landscape.
  final Axis axis;

  /// Height of a dock button when the dock is horizontal.
  static const double buttonHeight = 64;

  /// Width of the dock when it is vertical.
  static const double verticalWidth = 92;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = PracticeStrings.of(context);
    final vertical = axis == Axis.vertical;
    return clampChromeText(
      context,
      ListenableBuilder(
        listenable: registry,
        builder: (context, _) {
          final buttons = <Widget>[
            for (final id in PracticeToolId.values)
              _wrap(
                vertical,
                DockButton(
                  tool: registry.tool(id),
                  label: s.dockLabel(id, system),
                  name: s.toolName(id, system),
                  selected: selected == id,
                  vertical: vertical,
                  onToggle: () => registry.toggle(id),
                  onOpen: () => onOpen(id),
                ),
              ),
          ];
          return Semantics(
            container: true,
            label: s.practiceTools,
            child: Material(
              color: p.surface,
              elevation: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    top: vertical
                        ? BorderSide.none
                        : BorderSide(color: p.divider),
                    left: vertical
                        ? BorderSide(color: p.divider)
                        : BorderSide.none,
                  ),
                ),
                child: vertical
                    ? SizedBox(
                        width: verticalWidth,
                        child: Column(children: buttons),
                      )
                    : Row(children: buttons),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _wrap(bool vertical, Widget child) => vertical
      ? Expanded(child: child)
      : Expanded(
          child: SizedBox(height: buttonHeight, child: child),
        );
}

/// One dock button. At least 56dp tall and, with five across, 64dp wide on a
/// 320dp phone.
class DockButton extends StatelessWidget {
  const DockButton({
    super.key,
    required this.tool,
    required this.label,
    required this.name,
    required this.selected,
    required this.vertical,
    required this.onToggle,
    required this.onOpen,
  });

  final PracticeTool tool;
  final String label;
  final String name;
  final bool selected;
  final bool vertical;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = PracticeStrings.of(context);
    return ListenableBuilder(
      listenable: tool,
      builder: (context, _) {
        final running = tool.isRunning;
        final transport = tool.id.transport;
        final fg = running
            ? p.onRunning
            : selected
            ? p.onSelected
            : p.text;
        final bg = running
            ? p.running
            : selected
            ? p.selected
            : Colors.transparent;
        final hint = transport
            ? (running ? s.stopTool(name) : s.startTool(name))
            : s.openTool(name);
        return Semantics(
          button: true,
          selected: selected,
          toggled: transport ? running : null,
          label: name,
          hint: hint,
          onLongPress: transport ? onOpen : null,
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Material(
              color: bg,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: transport ? onToggle : onOpen,
                onLongPress: transport ? onOpen : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              running && transport
                                  ? Icons.stop_rounded
                                  : toolIcon(tool.id),
                              size: 28,
                              color: fg,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              label,
                              maxLines: 1,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: fg,
                                    fontWeight: selected || running
                                        ? FontWeight.w800
                                        : FontWeight.w600,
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
          ),
        );
      },
    );
  }
}

/// A strip above the dock listing every running tool with its status and a
/// stop button. Tapping the name opens the tool's screen. Collapses to
/// nothing when nothing runs.
class RunningStrip extends StatelessWidget {
  const RunningStrip({
    super.key,
    required this.registry,
    required this.system,
    required this.onOpen,
  });

  final PracticeToolRegistry registry;
  final MusicSystem system;
  final ValueChanged<PracticeToolId> onOpen;

  /// Height of the strip when something is running.
  static const double height = 64;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = PracticeStrings.of(context);
    return clampChromeText(
      context,
      ListenableBuilder(
        listenable: registry,
        builder: (context, _) {
          final running = registry.running;
          if (running.isEmpty) return const SizedBox.shrink();
          return Semantics(
            container: true,
            liveRegion: true,
            label: s.running,
            child: Container(
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: p.raised,
                border: Border(top: BorderSide(color: p.divider)),
              ),
              child: Row(
                children: <Widget>[
                  for (final tool in running)
                    Expanded(
                      child: _RunningItem(
                        tool: tool,
                        name: s.toolName(tool.id, system),
                        onOpen: () => onOpen(tool.id),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RunningItem extends StatelessWidget {
  const _RunningItem({
    required this.tool,
    required this.name,
    required this.onOpen,
  });

  final PracticeTool tool;
  final String name;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = PracticeStrings.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: tool,
      builder: (context, _) {
        final summary = tool.summary;
        return Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                button: true,
                label: summary == null ? name : '$name, $summary',
                hint: s.openTool(name),
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onOpen,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Row(
                      children: <Widget>[
                        const SizedBox(width: 6),
                        Icon(toolIcon(tool.id), color: p.running, size: 24),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: p.text,
                                  fontSize: 14,
                                ),
                              ),
                              if (summary != null)
                                Text(
                                  summary,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: p.running,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: s.stopTool(name),
              excludeSemantics: true,
              child: SizedBox.square(
                dimension: 56,
                child: Material(
                  color: p.running,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: tool.stop,
                    child: Icon(
                      Icons.stop_rounded,
                      color: p.onRunning,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
