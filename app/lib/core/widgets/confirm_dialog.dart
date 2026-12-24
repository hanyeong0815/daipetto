import 'package:flutter/material.dart';

import '../l10n.dart';

/// 確認ダイアログ。[okLabel] を押した場合だけ true。
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String okLabel = 'OK',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: message == null ? null : Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(okLabel),
          ),
        ],
      ),
    ) ??
    false;
