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

  @override
  Widget build(BuildContext context) {
    // The open sidebar on wide windows is drawn by AppShell, outside the page.
    final wide = Sidebar.isWide(context);
    return Scaffold(
      // On the player page the display runs up behind a clear title bar.
      extendBodyBehindAppBar: route == Screen.home,
      appBar: AppBar(
        title: Text(title),
        // Narrow: the default button opens the drawer over the page.
        // Wide: the button shows or hides the sidebar beside the page.
        leading: wide
            ? IconButton(
                icon: const Icon(Icons.menu),
                tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
                onPressed: () => Sidebar.toggle(context),
              )
            : null,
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
  }
}
