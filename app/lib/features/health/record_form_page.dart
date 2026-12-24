// 健康記録とワクチン予定の入力画面で共通の部品。
import 'package:flutter/material.dart';

import '../../core/date/jst.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../auth/auth_form.dart';
import '../../core/l10n.dart';
import '../../core/widgets/revalidate_on_locale_change.dart';

/// 全画面の入力フォーム。変更があれば閉じる前に確認し、送信中は閉じない。
class RecordFormPage extends StatelessWidget {
  const RecordFormPage({
    super.key,
    required this.title,
    required this.formKey,
    required this.dirty,
    required this.busy,
    required this.error,
    required this.submitLabel,
    required this.onSubmit,
    required this.onChanged,
    required this.children,
  });

  final String title;
  final GlobalKey<FormState> formKey;
  final bool dirty;
  final bool busy;
  final String? error;
  final String submitLabel;
  final VoidCallback onSubmit;
  final VoidCallback onChanged;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty && !busy,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop || busy) return;
      final discard = await showConfirmDialog(
        context,
        title: context.l10n.discardTitle,
        okLabel: context.l10n.discardOk,
      );
      if (discard && context.mounted) Navigator.pop(context);
    },
    child: Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Spacing.md),
          child: Form(
            key: formKey,
            onChanged: onChanged,
            child: RevalidateOnLocaleChange(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...children,
                  const SizedBox(height: Spacing.md),
                  if (error != null) FormErrorText(error!),
                  SubmitButton(
                    label: submitLabel,
                    busy: busy,
                    onPressed: onSubmit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// 日付を選ぶ。[initial] が範囲外でも選択中のままにできるように範囲を広げる。
Future<DateTime?> pickDate(
  BuildContext context, {
  required DateTime initial,
  DateTime? last,
  String? helpText,
  String? confirmText,
}) {
  final today = todayJst();
  final first = DateTime.utc(2000);
  final end = last ?? DateTime.utc(today.year + 10, 12, 31);
  return showDatePicker(
    context: context,
    builder: datePickerBuilder,
    initialDate: initial,
    currentDate: today,
    firstDate: initial.isBefore(first) ? initial : first,
    lastDate: initial.isAfter(end) ? initial : end,
    helpText: helpText,
    confirmText: confirmText,
  );
}

/// タップして日付を選ぶ行。
class DateTile extends StatelessWidget {
  const DateTile({
    super.key,
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(formatDate(date)),
    trailing: Icon(Icons.calendar_today, semanticLabel: context.l10n.pickDate),
    onTap: onTap,
  );
}
