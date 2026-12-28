import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return UiScaffold(
      appBar: const UiAppBar(title: 'Settings'),
      scrollable: true,
      body: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiListGroup(
            header: 'Privacy',
            children: [
              UiListTile(
                'On-device diagnostics',
                subtitle: 'Microphone samples, camera metadata and sensor streams run strictly in memory on your phone.',
                icon: Icons.lock_rounded,
                iconStatus: UiStatus.success,
                maxSubtitleLines: 4,
              ),
            ],
          ),
          UiGap(UiSpace.lg),
          UiAppearanceSection(),
          UiGap(UiSpace.lg),
          UiUpdateSection(storeId: 'device-test'),
        ],
      ),
    );
  }
}
