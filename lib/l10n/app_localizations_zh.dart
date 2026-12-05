// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get listenNow => '立即收听！';

  @override
  String get contentSection => '热门内容';

  @override
  String get website => '网站';

  @override
  String get socialSection => '社交媒体';

  @override
  String get contactSection => '联系我们';

  @override
  String get email => '电子邮件';

  @override
  String get location => '位置';

  @override
  String get extraSection => '更多';

  @override
  String get settings => '设置';

  @override
  String get notFound => '404：哎呀，此路不通';

  @override
  String get play => '播放';

  @override
  String get pause => '暂停';

  @override
  String get statusLoading => '加载中';

  @override
  String get statusReady => '就绪';

  @override
  String get statusIdle => '空闲';

  @override
  String get statusBuffering => '缓冲中';

  @override
  String get statusError => '错误';

  @override
  String get statusAudio => '音频';

  @override
  String get variousSong => '各类歌曲';

  @override
  String get variousArtist => '各类艺人';

  @override
  String get sectionAppearance => '外观';

  @override
  String get theme => '主题';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get language => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get sectionPlayback => '播放设置';

  @override
  String get streamSource => '音源';

  @override
  String sourceFallback(String failed, String source) {
    return '$failed 不可用。正在从 $source 播放。';
  }

  @override
  String get allSourcesFailed => '无法连接任何音源。请点按播放重试。';

  @override
  String get volume => '音量';

  @override
  String get playerDisplay => '播放器显示';

  @override
  String get displayLogo => 'MKR 标志';

  @override
  String get displayCover => '歌曲封面';

  @override
  String get displayWave => '音频波形（平直）';

  @override
  String get displayWaveCircle => '音频波形（环形）';

  @override
  String get displayLyrics => '歌词';

  @override
  String get lyricsLoading => '正在查找歌词…';

  @override
  String get lyricsNone => '这首歌暂无歌词';

  @override
  String get mute => '静音';

  @override
  String get unmute => '取消静音';
}
