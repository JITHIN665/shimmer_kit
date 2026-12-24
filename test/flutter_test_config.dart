import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

/// Every widget test fails if it leaves something undisposed.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // On the web, Flutter keeps pictures of its own after a screenshot.
  if (!kIsWeb) {
    LeakTesting.enable();
    // flutter_test keeps some objects of its own.
    LeakTesting.settings = LeakTesting.settings.withIgnored(createdByTestHelpers: true);
  }
  await testMain();
}
