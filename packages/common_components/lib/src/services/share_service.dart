import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:locale/localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

/// Shares a pre-formatted event text via the native share sheet.
///
/// Pass [context] so that on iOS the share sheet can be anchored to the
/// calling widget's position. A screen-center fallback is used when the
/// context is unavailable or the widget has no layout size yet.
Future<void> shareEvent({
  required String title,
  String? dateLine,
  String? address,
  String? websiteUrl,
  BuildContext? context,
}) async {
  final parts = <String>[
    title,
    if (websiteUrl != null && websiteUrl.isNotEmpty) websiteUrl,
  ];

  await Share.share(
    parts.join('\n\n'),
    sharePositionOrigin: _shareOrigin(context),
  );
}

/// Shares a message with links to the app's Play Store and (if resolvable)
/// App Store listings, via the native share sheet.
///
/// Both links are always included regardless of the current device's
/// platform, since the recipient may be on either platform. The App Store
/// link is looked up from Apple's public iTunes Lookup API by bundle id and
/// is omitted if it can't be resolved (e.g. the app isn't published yet).
Future<void> shareApp({BuildContext? context}) async {
  final origin = _shareOrigin(context);

  final info = await PackageInfo.fromPlatform();
  final androidUrl =
      'https://play.google.com/store/apps/details?id=${info.packageName}';
  final iosUrl = await _resolveIosAppStoreUrl(info.packageName);

  final lines = [
    'share_app_message'.trParams({'appName': info.appName}),
    '',
    'Android: $androidUrl',
    if (iosUrl != null) 'iOS: $iosUrl',
  ];

  await Share.share(lines.join('\n'), sharePositionOrigin: origin);
}

Future<String?> _resolveIosAppStoreUrl(String bundleId) async {
  try {
    final client = HttpClient();
    final request = await client.getUrl(
      Uri.https('itunes.apple.com', '/lookup', {'bundleId': bundleId}),
    );
    final response = await request.close().timeout(const Duration(seconds: 5));
    final body = await response.transform(utf8.decoder).join();
    client.close();

    final results =
        (jsonDecode(body) as Map<String, dynamic>)['results'] as List?;
    if (results == null || results.isEmpty) return null;
    return (results.first as Map<String, dynamic>)['trackViewUrl'] as String?;
  } catch (_) {
    return null;
  }
}

Rect _shareOrigin(BuildContext? context) {
  if (context != null) {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && box.size != Size.zero) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
  }
  return _screenCenterRect();
}

/// Shares a listing's title, a short summary, and its link via the native
/// share sheet. Pass [context] so that on iOS the share sheet can be
/// anchored to the calling widget's position.
Future<void> shareListing({
  required String title,
  String? summary,
  String? url,
  BuildContext? context,
}) async {
  final parts = <String>[
    title,
    if (summary != null && summary.isNotEmpty) summary,
    if (url != null && url.isNotEmpty) url,
  ];

  Rect origin = _screenCenterRect();

  if (context != null) {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && box.size != Size.zero) {
      origin = box.localToGlobal(Offset.zero) & box.size;
    }
  }

  await Share.share(parts.join('\n\n'), sharePositionOrigin: origin);
}

Rect _screenCenterRect() {
  final view = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
  if (view == null) return const Rect.fromLTWH(100, 100, 200, 200);
  final size = view.physicalSize / view.devicePixelRatio;
  return Rect.fromCenter(
    center: Offset(size.width / 2, size.height / 2),
    width: 1,
    height: 1,
  );
}
