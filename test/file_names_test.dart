@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no file name ends in host.dart, which hangs browser tests in apps', () {
    final names = Directory('lib').listSync(recursive: true).map((file) => file.path);
    expect(names, isNotEmpty);
    expect(names.where((name) => name.endsWith('host.dart')), isEmpty);
  });
}
