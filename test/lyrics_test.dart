import 'package:flutter_test/flutter_test.dart';
import 'package:mkr_flutter/utils/lyrics.dart';
import 'package:mkr_flutter/utils/radio_source.dart';

void main() {
  test('LRC lines parse, sort, and find the current line', () {
    final lines = parseLrc('''
[ar: Band]
[00:12.50] second
[00:01.00][01:00.00] chorus
not a lyric
''');
    expect([for (final l in lines) l.text], ['chorus', 'second', 'chorus']);
    expect(lines[1].at, const Duration(milliseconds: 12500));
    expect(currentLine(lines, const Duration(milliseconds: 500)), -1);
    expect(currentLine(lines, const Duration(seconds: 13)), 1);
    expect(currentLine(lines, const Duration(minutes: 5)), 2);
  });

  test('song start time and length come from the metadata', () {
    final item = parseFastcast({
      'results': [
        {'id': 1, 'title': 'T', 'author': 'A', 'ts': 1000, 'length': 2500},
      ],
    })!;
    expect(item.extras?[kStartedAt], 1000);
    expect(item.duration, const Duration(milliseconds: 2500));
  });
}
