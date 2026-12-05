import 'dart:async';

import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Runs before every test file in this package.
///
/// The app switches to offline/demo mode when `BASE_URL` is missing or a
/// `YOUR_...` placeholder (see `lib/core/utils/config_mode.dart`). Most tests
/// here verify the live API behaviour of services and controllers, so they
/// run with a placeholder backend URL by default. Offline-mode tests switch
/// back with `dotenv.loadFromString(envString: 'BASE_URL=YOUR_BASE_URL')`.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  dotenv.loadFromString(envString: 'BASE_URL=https://api.example.com');
  await testMain();
}
