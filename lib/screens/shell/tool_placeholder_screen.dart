import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_palette.dart';
import '../../music/practice_tool.dart';
import '../../widgets/glance.dart';
import '../../widgets/practice_strings.dart';
import 'practice_dock.dart';
import 'practice_services.dart';

/// Shown at a tool's route until its real screen is registered with
/// `PracticeToolRegistry.register(tool, screen: ...)`. It already drives the
/// tool, so the dock, the running strip and the wake lock can be tried today.
class ToolPlaceholderScreen extends StatelessWidget {
  const ToolPlaceholderScreen({super.key, required this.id});

  final PracticeToolId id;

  @override
  Widget build(BuildContext context) {
    final registry = context.read<PracticeServices>().tools;
    final system = context
        .read<PracticeServices>()
        .settings
        .settings
        .musicSystem;
    final s = PracticeStrings.of(context);
    final p = AppPalette.of(context);
    final theme = Theme.of(context);
    final tool = registry.tool(id);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ListenableBuilder(
              listenable: tool,
              builder: (context, _) => Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(toolIcon(id), size: 56, color: p.accent),
                  const SizedBox(height: 12),
                  Text(
                    s.toolName(id, system),
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.toolPlaceholderBody,
                    style: theme.textTheme.bodyMedium?.copyWith(color: p.muted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  if (tool.summary != null && tool.isRunning)
                    BigReadout(tool.summary!, size: 64, color: p.running),
                  const SizedBox(height: 16),
                  if (id.transport)
                    TransportButton(
                      running: tool.isRunning,
                      onPressed: () => registry.toggle(id),
                      startLabel: s.startTool(s.toolName(id, system)),
                      stopLabel: s.stopTool(s.toolName(id, system)),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    s.toolComingSoon,
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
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
