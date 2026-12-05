import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mkr_flutter/utils/radio_source.dart';

void main() {
  test('fastcast history maps to MediaItem', () {
    final item = parseFastcast({
      'results': [
        {
          'id': 967059,
          'title': 'MAMA',
          'author': 'Astral Angels',
          'album': 'MAMA',
          'img_url': 'https://x/a_sm',
          'img_large_url': 'https://x/a.jpg',
        },
      ],
    })!;
    expect(item.title, 'MAMA');
    expect(item.artist, 'Astral Angels');
    expect(item.album, 'MAMA');
    expect(item.artUri.toString(), 'https://x/a.jpg');
  });

  test('AzuraCast nowplaying maps to MediaItem', () {
    final item = parseAzuraCast({
      'is_online': true,
      'now_playing': {
        'song': {
          'id': 'abc',
          'title': 'Lagu',
          'artist': 'Band',
          'album': 'Album',
          'art': 'https://y/art.jpg',
        },
      },
    })!;
    expect([item.title, item.artist, item.album], ['Lagu', 'Band', 'Album']);
    expect(item.artUri.toString(), 'https://y/art.jpg');
  });

  test('offline or malformed responses give null', () {
    expect(
      parseAzuraCast({
        'is_online': false,
        'now_playing': {'song': {}},
      }),
      isNull,
    );
    expect(parseFastcast({'results': []}), isNull);
    expect(parseFastcast('nope'), isNull);
  });

  test('a new song with the same id is a different item', () {
    MediaItem item(String title) => parseFastcast({
      'results': [
        {'id': 1, 'title': title, 'author': 'A'},
      ],
    })!;
    expect(item('One') == item('Two'), isFalse);
  });

  test('failover tries each source once, starting at the given one', () {
    const sources = [fastcastSource, inHouseSource];
    expect(failoverOrder(sources, fastcastSource), sources);
    expect(failoverOrder(sources, inHouseSource), [
      inHouseSource,
      fastcastSource,
    ]);
  });

  test('switch button cycles through the sources', () {
    const sources = [inHouseSource, fastcastSource];
    expect(nextSource(sources, inHouseSource), fastcastSource);
    expect(nextSource(sources, fastcastSource), inHouseSource);
  });

  test('fastcast keeps the medium cover as a backup, skips empty URLs', () {
    track(Map<String, dynamic> imgs) => parseFastcast({
      'results': [
        {'id': 1, 'title': 'T', 'author': 'A', ...imgs},
      ],
    })!;
    final both = track({
      'img_large_url': 'https://x/l',
      'img_medium_url': 'https://x/m',
    });
    expect(both.artUri.toString(), 'https://x/l');
    expect(both.extras?[kArtAlt], 'https://x/m');

    final emptyLarge = track({
      'img_large_url': '',
      'img_medium_url': 'https://x/m',
    });
    expect(emptyLarge.artUri.toString(), 'https://x/m');
    expect(emptyLarge.extras?[kArtAlt], isNull);
  });
}
