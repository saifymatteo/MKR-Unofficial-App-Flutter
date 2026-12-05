import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:mkr_flutter/l10n/app_localizations.dart';
import 'package:mkr_flutter/utils/app_locale.dart';
import 'package:mkr_flutter/utils/constant.dart';
import 'package:mkr_flutter/utils/player_prefs.dart';
import 'package:mkr_flutter/utils/radio_source.dart';

/// Language names in their own script, so users can find theirs.
const _languageNames = {
  'en': 'English',
  'ms': 'Bahasa Melayu',
  'zh': '中文',
  'ta': 'தமிழ்',
};

class SettingScreen extends StatelessWidget {
  const SettingScreen({super.key, required this.audioHandler});

  final AudioHandler audioHandler;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        // Keep the settings readable on wide screens.
        constraints: const BoxConstraints(maxWidth: 480),
        child: Theme(
          // No hover tint on the rows; taps show a rounded ripple.
          data: Theme.of(context).copyWith(
            hoverColor: Colors.transparent,
            listTileTheme: ListTileThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          child: ListView(
            // Side gap so the rounded ripple does not touch the screen edge.
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
            children: [
              _SectionHeader(l10n.sectionAppearance),
              ValueListenableBuilder(
                valueListenable: AdaptiveTheme.of(context).modeChangeNotifier,
                builder: (_, mode, child) {
                  return _MenuRow<AdaptiveThemeMode>(
                    icon: Icons.dark_mode_outlined,
                    title: l10n.theme,
                    value: mode,
                    options: {
                      AdaptiveThemeMode.system: l10n.languageSystem,
                      AdaptiveThemeMode.light: l10n.themeLight,
                      AdaptiveThemeMode.dark: l10n.themeDark,
                    },
                    onSelected: AdaptiveTheme.of(context).setThemeMode,
                  );
                },
              ),
              ValueListenableBuilder(
                valueListenable: AppLocale.notifier,
                builder: (_, locale, child) {
                  return _MenuRow<String?>(
                    icon: Icons.language,
                    title: l10n.language,
                    value: locale?.languageCode,
                    options: {
                      null: l10n.languageSystem,
                      for (final l in AppLocalizations.supportedLocales)
                        l.languageCode: _languageNames[l.languageCode]!,
                    },
                    onSelected: (code) =>
                        AppLocale.set(code == null ? null : Locale(code)),
                  );
                },
              ),
              const Divider(height: 32),
              _SectionHeader(l10n.sectionPlayback),
              ValueListenableBuilder(
                valueListenable: PlayerPrefs.display,
                builder: (_, display, child) => _MenuRow<PlayerDisplay>(
                  icon: Icons.wallpaper,
                  title: l10n.playerDisplay,
                  value: display,
                  options: {
                    PlayerDisplay.logo: l10n.displayLogo,
                    PlayerDisplay.cover: l10n.displayCover,
                    PlayerDisplay.wave: l10n.displayWave,
                    PlayerDisplay.circle: l10n.displayWaveCircle,
                    PlayerDisplay.lyrics: l10n.displayLyrics,
                  },
                  onSelected: PlayerPrefs.setDisplay,
                ),
              ),
              StreamBuilder<dynamic>(
                stream: audioHandler.customState,
                builder: (context, snapshot) {
                  final current = snapshot.data is RadioSource
                      ? snapshot.data as RadioSource
                      : null;
                  return _MenuRow<String>(
                    icon: Icons.radio,
                    title: l10n.streamSource,
                    value: current?.name,
                    options: {for (final s in radioSources) s.name: s.label},
                    onSelected: (name) =>
                        audioHandler.customAction('setSource', {'name': name}),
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: kMKRColorMain, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// One-line row: icon, title, and the current value. Tap to pick from a menu.
/// The value shrinks with an ellipsis, so long translations still fit.
class _MenuRow<T> extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.options,
    required this.onSelected,
  });

  final IconData icon;
  final String title;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T> onSelected;

  /// Opens the menu under the value, right-aligned to the dropdown arrow.
  Future<void> _open(BuildContext valueContext) async {
    final box = valueContext.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(valueContext).context.findRenderObject()! as RenderBox;
    final topLeft = box.localToGlobal(
      Offset(0, box.size.height),
      ancestor: overlay,
    );
    final rect = topLeft & Size(box.size.width, 0);
    final picked = await showMenu<_Pick<T>>(
      context: valueContext,
      // The value sits nearer the right edge, so Flutter aligns the menu's
      // right edge with the value's right edge.
      position: RelativeRect.fromRect(rect, Offset.zero & overlay.size),
      items: [
        for (final MapEntry(:key, value: label) in options.entries)
          PopupMenuItem(
            value: _Pick(key),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(child: Text(label, textAlign: TextAlign.end)),
                const SizedBox(width: 8),
                Icon(
                  Icons.check,
                  size: 18,
                  color: key == value ? kMKRColorMain : Colors.transparent,
                ),
              ],
            ),
          ),
      ],
    );
    if (picked != null) onSelected(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (rowContext) {
        late BuildContext valueContext;
        return ListTile(
          leading: Icon(icon),
          title: Text(title),
          trailing: Builder(
            builder: (context) {
              valueContext = context;
              return ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        options[value] ?? '…',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: kMKRColorMain),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              );
            },
          ),
          onTap: () => _open(valueContext),
        );
      },
    );
  }
}

/// Wraps a pick so a null option ("System") is not mistaken for "dismissed".
class _Pick<T> {
  const _Pick(this.value);
  final T value;
}
