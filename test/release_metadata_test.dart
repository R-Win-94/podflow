import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('release documentation matches pubspec version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match =
        RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+', multiLine: true)
            .firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml has no semantic version');

    final version = match!.group(1)!;
    final english = File('README.md').readAsStringSync();
    final german = File('README.de.md').readAsStringSync();
    final releaseDocs = File('docs/release.md').readAsStringSync();

    expect(english, contains('v$version'));
    expect(german, contains('v$version'));
    expect(releaseDocs, contains('v$version'));
  });
}
