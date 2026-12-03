import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the device's default map app navigating to [lat]/[lng].
///
/// Uses Apple Maps on iOS and a `geo:` intent (device's map-app chooser) on
/// Android, falling back to the Google Maps web URL if neither can be
/// launched.
Future<void> openMapForCoordinates(
  double lat,
  double lng, {
  String? label,
}) async {
  final encodedLabel = Uri.encodeComponent(
    label?.isNotEmpty == true ? label! : '$lat,$lng',
  );

  final Uri primaryUri = Platform.isIOS
      ? Uri.parse('https://maps.apple.com/?q=$encodedLabel&ll=$lat,$lng')
      : Uri.parse('geo:$lat,$lng?q=$lat,$lng($encodedLabel)');

  final Uri fallbackUri = Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
  );

  try {
    if (await canLaunchUrl(primaryUri)) {
      await launchUrl(primaryUri, mode: LaunchMode.externalApplication);
      return;
    }
    await launchUrl(fallbackUri, mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('Exception launching map app: $e');
  }
}

/// Opens the device's default map app searching for [query], for places that
/// have an address but no coordinates. No-op for an empty/blank query.
///
/// Uses Apple Maps on iOS and a `geo:` search intent on Android, falling back
/// to the Google Maps web search if neither can be launched. The map app
/// resolves the text itself, so an incomplete address may land on the wrong
/// place.
Future<void> openMapForAddress(String query) async {
  final trimmed = query.trim();
  if (trimmed.isEmpty) return;
  final encoded = Uri.encodeComponent(trimmed);

  final Uri primaryUri = Platform.isIOS
      ? Uri.parse('https://maps.apple.com/?q=$encoded')
      : Uri.parse('geo:0,0?q=$encoded');

  final Uri fallbackUri = Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=$encoded',
  );

  try {
    if (await canLaunchUrl(primaryUri)) {
      await launchUrl(primaryUri, mode: LaunchMode.externalApplication);
      return;
    }
    await launchUrl(fallbackUri, mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('Exception launching map app: $e');
  }
}

/// Opens the device's default phone dialer pre-filled with [phoneNumber].
/// No-op for an empty/blank number.
Future<void> launchDialer(String phoneNumber) async {
  if (phoneNumber.trim().isEmpty) return;
  final uri = Uri(scheme: 'tel', path: phoneNumber);
  try {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  } catch (e) {
    debugPrint('Exception launching dialer: $e');
  }
}

/// Opens the device's default mail app addressed to [email]. No-op for an
/// empty/blank address.
Future<void> launchEmail(String email) async {
  if (email.trim().isEmpty) return;
  final uri = Uri(scheme: 'mailto', path: email);
  try {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  } catch (e) {
    debugPrint('Exception launching mail app: $e');
  }
}
