import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:mkr_flutter/utils/constant.dart';
import 'package:mkr_flutter/utils/radio_source.dart';

class SettingScreen extends StatelessWidget {
  const SettingScreen({super.key, required this.audioHandler});

  final AudioHandler audioHandler;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        // Keep the settings readable on wide screens.
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ValueListenableBuilder(
                valueListenable: AdaptiveTheme.of(context).modeChangeNotifier,
                builder: (_, mode, child) {
                  return ListTile(
                    title: const Text('Dark mode'),
                    trailing: Switch(
                      onChanged: (value) {
                        if (mode == AdaptiveThemeMode.dark) {
                          AdaptiveTheme.of(context).setLight();
                        } else {
                          AdaptiveTheme.of(context).setDark();
                        }
                      },
                      value: switch (mode) {
                        AdaptiveThemeMode.dark => true,
                        AdaptiveThemeMode.light => false,
                        _ => false,
                      },
                      activeThumbColor: kMKRColorMain,
                    ),
                  );
                },
              ),
              StreamBuilder<dynamic>(
                stream: audioHandler.customState,
                builder: (context, snapshot) {
                  final current = snapshot.data is RadioSource
                      ? snapshot.data as RadioSource
                      : null;
                  return ListTile(
                    title: const Text('Stream source'),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SegmentedButton<String>(
                          showSelectedIcon: false,
                          segments: [
                            for (final source in radioSources)
                              ButtonSegment(
                                value: source.name,
                                label: Text(source.label),
                              ),
                          ],
                          selected: {if (current != null) current.name},
                          emptySelectionAllowed: true,
                          onSelectionChanged: (picked) {
                            if (picked.isEmpty) return;
                            audioHandler.customAction('setSource', {
                              'name': picked.first,
                            });
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
