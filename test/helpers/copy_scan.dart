import 'dart:io';

import 'package:doji_app/core/copy_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks every quoted string in [paths] (files or folders) against the copy
/// rules and [banned]. Returns how many strings were checked.
int scanCopy(List<String> paths, {List<String> banned = const []}) {
  final single = RegExp(r"'((?:[^'\\\n]|\\.)*)'");
  final dbl = RegExp(r'"((?:[^"\\\n]|\\.)*)"');
  final files = [
    for (final p in paths)
      if (FileSystemEntity.isDirectorySync(p))
        ...Directory(p).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))
      else
        File(p),
  ];
  var n = 0;
  for (final f in files) {
    for (final line in f.readAsLinesSync()) {
      final t = line.trimLeft();
      if (t.startsWith('import ') || t.startsWith('//')) continue;
      for (final m in [...single.allMatches(line), ...dbl.allMatches(line)]) {
        final s = m.group(1)!.toLowerCase();
        n++;
        expect(breaksCopyRules(s), isFalse, reason: '${f.path}: $s');
        for (final b in banned) {
          expect(s.contains(b), isFalse, reason: '${f.path}: "$b" in $s');
        }
      }
    }
  }
  return n;
}
