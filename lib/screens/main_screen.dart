import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:mkr_flutter/components/drawer.dart';
import 'package:mkr_flutter/components/player_banner.dart';
import 'package:mkr_flutter/main.dart';

import 'package:mkr_flutter/screens/listen_now_screen.dart';
import 'package:mkr_flutter/screens/settings_screen.dart';
import 'package:mkr_flutter/screens/error_screen.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({
    super.key,
    required this.audioHandler,
    required this.title,
    required this.route,
  });

  final AudioHandler audioHandler;
  final String title;
  final String route;

  /// From this width the sidebar stays open beside the page
  /// (Material's "expanded" window size).
  static const _sidebarWidth = 840.0;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= _sidebarWidth;
    final page = Scaffold(
      // On the player page the display runs up behind a clear title bar.
      extendBodyBehindAppBar: route == Screen.home,
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: !wide,
        backgroundColor: route == Screen.home ? Colors.transparent : null,
        scrolledUnderElevation: route == Screen.home ? 0 : null,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: PlayerBanner(audioHandler: audioHandler),
      drawer: wide ? null : const DrawerNav(),
      body: Navigator(
        onGenerateRoute: (settings) {
          return MaterialPageRoute(
            settings: settings,
            builder: switch (route) {
              Screen.home => (context) => ListenNowScreen(
                audioHandler: audioHandler,
              ),
              Screen.settingsScreen => (context) => SettingScreen(
                audioHandler: audioHandler,
              ),
              _ => (context) => const ErrorScreen(),
            },
          );
        },
      ),
    );
    if (!wide) return page;
    return Row(
      children: [
        const DrawerNav(permanent: true),
        const VerticalDivider(width: 1),
        Expanded(child: page),
      ],
    );
  }
}
