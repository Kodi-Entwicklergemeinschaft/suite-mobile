import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'common_text.dart';

// Gateway hosts of the backend, one per environment. Replace these
// placeholder hosts with your own deployment's API hosts.
const _environmentByHost = {
  'dev-api.example.com': 'development',
  'staging-api.example.com': 'staging',
  'uat-api.example.com': 'uat',
  'api.example.com': 'production',
};

/// Maps BASE_URL from .env to its environment by exact host. A missing or
/// empty URL gives `unknown`; any other host gives `unknown (<host>)`.
@visibleForTesting
String environmentForBaseUrl(String? baseUrl) {
  final host = Uri.tryParse(baseUrl?.trim() ?? '')?.host.toLowerCase() ?? '';
  if (host.isEmpty) return 'unknown';
  return _environmentByHost[host] ?? 'unknown ($host)';
}

/// Shows the "Build info" dialog: environment (from BASE_URL),
/// version, build number and package name.
Future<void> showBuildInfoDialog(BuildContext context) async {
  final environment = environmentForBaseUrl(dotenv.env['BASE_URL']);
  String version = '-';
  String build = '-';
  String packageName = '-';
  try {
    // Version and build come from the pubspec `version: <version>+<build>`.
    final info = await PackageInfo.fromPlatform();
    version = info.version;
    build = info.buildNumber;
    packageName = info.packageName;
  } catch (error) {
    debugPrint('Build info: could not read package info: $error');
  }
  if (!context.mounted) return;
  final rows = <MapEntry<String, String>>[
    MapEntry('Environment', environment),
    MapEntry('Version', version),
    MapEntry('Build number', build),
    MapEntry('Package name', packageName),
  ];
  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final isDark = theme.brightness == Brightness.dark;
      final onSurface = theme.colorScheme.onSurface;
      return AlertDialog(
        // In dark mode the page background is almost the same as the sheet
        // behind the dialog, so lift the dialog with a light tint and a thin
        // outline to keep its edges visible.
        backgroundColor: isDark
            ? Color.alphaBlend(
                onSurface.withValues(alpha: 0.12),
                theme.scaffoldBackgroundColor,
              )
            : theme.scaffoldBackgroundColor,
        shape: isDark
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
                side: BorderSide(color: onSurface.withValues(alpha: 0.3)),
              )
            : null,
        title: CommonText(
          titleText: 'Build info',
          textStyle: theme.textTheme.titleMedium,
          isHeader: true,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CommonText(
                      titleText: row.key,
                      textStyle: theme.textTheme.bodySmall?.copyWith(
                        color: onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    // Selectable so QA can copy the values. CommonText has no
                    // selectable mode, so reuse its style resolution to keep
                    // the same font as the rest of the dialog.
                    SelectableText(
                      row.value,
                      style: CommonText.resolveStyle(
                        dialogContext,
                        theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            // CommonText defaults to onSurface, so set the button color
            // explicitly. Primary is invisible on the dark dialog in
            // template_a, so use the secondary accent in dark mode.
            child: CommonText(
              titleText: 'Close',
              textStyle: TextStyle(
                color: isDark
                    ? theme.colorScheme.secondary
                    : theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Counts quick, consecutive taps and shows the build info dialog when
/// [tapTarget] is reached. Use it directly where a widget already owns its
/// `onTap`; otherwise wrap the widget in [BuildInfoTapDetector].
class BuildInfoTapCounter {
  BuildInfoTapCounter({this.tapTarget = 10});

  final int tapTarget;
  int _tapCount = 0;
  Timer? _resetTimer;

  void tap(BuildContext context) {
    _resetTimer?.cancel();
    _tapCount++;
    if (_tapCount >= tapTarget) {
      _tapCount = 0;
      showBuildInfoDialog(context);
      return;
    }
    // Taps must be quick and consecutive; otherwise start over.
    _resetTimer = Timer(const Duration(seconds: 2), () => _tapCount = 0);
  }

  void dispose() => _resetTimer?.cancel();
}

/// Wraps [child] and shows the build info dialog after [tapTarget] quick,
/// consecutive taps.
class BuildInfoTapDetector extends StatefulWidget {
  final Widget child;
  final int tapTarget;

  const BuildInfoTapDetector({
    super.key,
    required this.child,
    this.tapTarget = 10,
  });

  @override
  State<BuildInfoTapDetector> createState() => _BuildInfoTapDetectorState();
}

class _BuildInfoTapDetectorState extends State<BuildInfoTapDetector> {
  late final BuildInfoTapCounter _counter = BuildInfoTapCounter(
    tapTarget: widget.tapTarget,
  );

  @override
  void dispose() {
    _counter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Hidden gesture: don't announce the wrapped text as tappable.
      excludeFromSemantics: true,
      onTap: () => _counter.tap(context),
      child: widget.child,
    );
  }
}
