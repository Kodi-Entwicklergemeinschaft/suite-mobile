import 'package:flutter/material.dart';
import 'common_sheet.dart';

/// Shared Yes/No-equivalent delete confirmation for listing cards — callers
/// pass their own already-localized strings so this stays decoupled from
/// any one package's translation table.
Future<bool> showDeleteListingConfirmation(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmText,
  required String cancelText,
}) async {
  final result = await CommonSheet.showConfirmation(
    context,
    title: title,
    content: message,
    confirmButtonText: confirmText,
    cancelButtonText: cancelText,
  );
  return result ?? false;
}
