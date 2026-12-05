import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:mkr_flutter/utils/constant.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mkr_flutter/main.dart';
import 'package:mkr_flutter/l10n/app_localizations.dart';

/// Whether the sidebar sits open beside the page. Wide windows (from
/// [breakpoint]) show it by default and narrow ones hide it. The menu button
/// overrides the default until the window crosses [breakpoint] again.
class Sidebar {
  Sidebar._();

  /// Material's "expanded" window width.
  static const breakpoint = 840.0;
  static const width = 304.0; // Drawer's default width

  /// The user's toggle, and whether the window was wide when they made it.
  static final _choice = ValueNotifier<({bool open, bool wide})?>(null);
  static Listenable get changes => _choice;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= breakpoint;

  /// True when the sidebar shows beside the page (wide windows only).
  static bool isOpen(BuildContext context) {
    final wide = isWide(context);
    final choice = _choice.value;
    if (choice == null || choice.wide != wide) return wide;
    return choice.open;
  }

  /// Width the open sidebar takes from the page, else 0.
  static double inset(BuildContext context) => isOpen(context) ? width + 1 : 0;

  static void toggle(BuildContext context) {
    _choice.value = (open: !isOpen(context), wide: isWide(context));
  }
}

class DrawerNav extends StatelessWidget {
  const DrawerNav({super.key, this.permanent = false});

  /// True when it sits beside the page on wide screens, not over it.
  final bool permanent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Drawer(
      width: Sidebar.width,
      elevation: permanent ? 0 : null,
      shape: permanent
          ? const RoundedRectangleBorder()
          : const RoundedRectangleBorder(
              borderRadius: BorderRadius.only(
                bottomRight: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
            ),
      child: ListView(
        children: [
          const DrawerHeader(
            child: Image(image: AssetImage('images/MKR-logo-long-blue.png')),
          ),
          ListTile(
            leading: FaIcon(FontAwesomeIcons.headphones, color: kMKRColorMain),
            title: Text(l10n.listenNow),
            onTap: () => Navigator.pushReplacementNamed(context, Screen.home),
          ),
          const Divider(height: 20, thickness: 1),
          Padding(
            padding: const EdgeInsets.only(left: 15, top: 10, bottom: 10),
            child: Text(l10n.contentSection),
          ),
          ListTile(
            leading: FaIcon(FontAwesomeIcons.earthAsia, color: kMKRColorMain),
            title: Text(l10n.website),
            onTap: () => _handleUrl('https://mykampusradio.com/'),
          ),
          ListTile(
            leading: FaIcon(FontAwesomeIcons.youtube, color: kMKRColorMain),
            title: const Text('YouTube'),
            onTap: () => _handleUrl(
              'https://www.youtube.com/channel/UC0wQr4JFllCGu5lehj4gHGw',
            ),
          ),
          const Divider(height: 20, thickness: 1),
          Padding(
            padding: const EdgeInsets.only(left: 15, top: 10, bottom: 10),
            child: Text(l10n.socialSection),
          ),
          ListTile(
            leading: FaIcon(FontAwesomeIcons.facebook, color: kMKRColorMain),
            title: const Text('Facebook'),
            onTap: () => _handleUrl('https://www.facebook.com/mykampusradio/'),
          ),
          ListTile(
            leading: FaIcon(FontAwesomeIcons.xTwitter, color: kMKRColorMain),
            title: const Text('X (Twitter)'),
            onTap: () => _handleUrl('https://twitter.com/mykampusradio'),
          ),
          // ListTile(
          //   leading: FaIcon(
          //     FontAwesomeIcons.squareInstagram,
          //     color: kMKRColorMain,
          //   ),
          //   title: const Text('Instagram'),
          //   onTap: () => _handleUrl('https://www.instagram.com/mykampus_radio'),
          // ),
          ListTile(
            leading: FaIcon(FontAwesomeIcons.tiktok, color: kMKRColorMain),
            title: const Text('TikTok'),
            onTap: () => _handleUrl('https://www.tiktok.com/@mykampus_radio'),
          ),
          const Divider(height: 20, thickness: 1),
          Padding(
            padding: const EdgeInsets.only(left: 15, top: 10, bottom: 10),
            child: Text(l10n.contactSection),
          ),
          ListTile(
            leading: Icon(Icons.email_rounded, color: kMKRColorMain),
            title: Text(l10n.email),
            onTap: () => _handleUrl(
              'mailto:mykampusradio@gmail.com?subject=Pertanyaan&body=##%20Dihantar%20dari%20aplikasi%20MKR%20##',
            ),
          ),
          // ListTile(
          //   leading: Icon(
          //     Icons.call,
          //     color: kMKRColorMain,
          //   ),
          //   title: const Text('Telephone'),
          //   onTap: () => _handleUrl('tel:+60395202595'),
          // ),
          // ListTile(
          //   leading: FaIcon(
          //     FontAwesomeIcons.squareWhatsapp,
          //     color: kMKRColorMain,
          //   ),
          //   title: const Text('WhatsApp'),
          //   onTap: () => _handleUrl('https://wa.me/60122970491'),
          // ),
          ListTile(
            leading: Icon(Icons.place, color: kMKRColorMain),
            title: Text(l10n.location),
            onTap: () => _handleUrl('https://goo.gl/maps/cjK65Rr6t2nw7aJE7'),
          ),
          const Divider(height: 20, thickness: 1),
          Padding(
            padding: const EdgeInsets.only(left: 15, top: 10, bottom: 10),
            child: Text(l10n.extraSection),
          ),
          ListTile(
            leading: Icon(Icons.settings, color: kMKRColorMain),
            title: Text(l10n.settings),
            onTap: () =>
                Navigator.pushReplacementNamed(context, Screen.settingsScreen),
          ),
        ],
      ),
    );
  }
}

void _handleUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri != null && await canLaunchUrl(uri)) {
    await launchUrl(uri);
  }
}
