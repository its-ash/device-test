import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:theme/theme.dart';

import '../core/probe_models.dart';
import '../state/probe_controller.dart';
import 'test_runner_screen.dart';

class CheckupScreen extends StatelessWidget {
  const CheckupScreen({super.key, required this.controller});

  final ProbeController controller;

  Future<void> _runGuided(BuildContext context) async {
    final queue = [
      for (final t in allProbeTests)
        if (controller.verdictOf(t.id) != TestVerdict.notPresent) t,
    ];
    for (final test in queue) {
      if (!context.mounted) return;
      final keepGoing = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => TestRunnerScreen(controller: controller, test: test, guided: true),
        ),
      );
      if (keepGoing != true) break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.summary;
        if (s == null) return const Center(child: UiSpinner());
        final groups = <String, List<ProbeTestDef>>{};
        for (final t in allProbeTests) {
          (groups[t.group] ??= []).add(t);
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(UiSpace.page, UiSpace.sm, UiSpace.page, UiSpace.xxl),
          children: [
            UiCard(
              variant: UiCardVariant.filled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${s.brand} ${s.model}', style: context.text.titleLarge),
                            Text('${s.soc} · ${s.androidVersion}', style: context.text.bodySmall),
                          ],
                        ),
                      ),
                      UiStatusPill(
                        '${controller.passedCount}/${controller.supportedCount} Passed',
                        status: controller.failedCount > 0
                            ? UiStatus.danger
                            : controller.passedCount == controller.supportedCount
                                ? UiStatus.success
                                : UiStatus.accent,
                      ),
                    ],
                  ),
                  const UiGap(UiSpace.md),
                  UiProgressBar(controller.progress),
                  const UiGap(UiSpace.lg),
                  Row(
                    children: [
                      Expanded(
                        child: UiButton(
                          'Run Full Checkup',
                          icon: Icons.play_arrow_rounded,
                          onPressed: () => _runGuided(context),
                        ),
                      ),
                      const UiGap(UiSpace.sm),
                      UiIconButton(
                        Icons.copy_rounded,
                        tooltip: 'Copy report',
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: controller.buildReport()));
                          if (context.mounted) {
                            context.showToast('Diagnostic report copied.', status: UiStatus.success);
                          }
                        },
                      ),
                      UiIconButton(
                        Icons.restart_alt_rounded,
                        tooltip: 'Reset results',
                        onPressed: controller.resetAll,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const UiGap(UiSpace.lg),
            for (final entry in groups.entries) ...[
              UiListGroup(
                header: entry.key,
                children: [
                  for (final t in entry.value)
                    UiListTile(
                      t.title,
                      subtitle: t.subtitle,
                      icon: t.icon,
                      iconStatus: controller.verdictOf(t.id).status,
                      trailing: UiStatusPill(
                        controller.verdictOf(t.id).label,
                        status: controller.verdictOf(t.id).status,
                      ),
                      chevron: controller.verdictOf(t.id) != TestVerdict.notPresent,
                      enabled: controller.verdictOf(t.id) != TestVerdict.notPresent,
                      onTap: controller.verdictOf(t.id) == TestVerdict.notPresent
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute<bool>(
                                  builder: (_) => TestRunnerScreen(controller: controller, test: t),
                                ),
                              ),
                    ),
                ],
              ),
              const UiGap(UiSpace.lg),
            ],
          ],
        );
      },
    );
  }
}
