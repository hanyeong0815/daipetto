import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../auth/auth_form.dart';
import '../auth/validators.dart';
import '../../core/l10n.dart';
import '../../core/widgets/revalidate_on_locale_change.dart';

/// 退会。消す情報と残す情報を示し、パスワードと最後の確認を求める。
class WithdrawalScreen extends ConsumerStatefulWidget {
  const WithdrawalScreen({super.key});

  @override
  ConsumerState<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends ConsumerState<WithdrawalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  ApiException? _error;

  /// 確認ダイアログの表示中と送信中。二重送信を防ぐ。
  bool _busy = false;
  bool _sending = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    _busy = true;
    final session = ref.read(sessionProvider.notifier);
    final confirmed = await showConfirmDialog(
      context,
      title: context.l10n.withdrawalConfirmTitle,
      message: context.l10n.withdrawalIrreversible,
      okLabel: context.l10n.withdrawalOk,
    );
    if (!confirmed || !mounted) {
      _busy = false;
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await session.withdraw(_password.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      _busy = false;
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(
      sessionProvider.select((s) => s.user?.isSystemAdmin ?? false),
    );
    final theme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: Spacing.sm),
      child: Semantics(
        header: true,
        child: Text(text, style: theme.titleMedium),
      ),
    );
    return PopScope(
      // 送信中に戻ると結果を表示できない
      canPop: !_sending,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.withdrawal)),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.md),
            child: Form(
              key: _formKey,
              child: RevalidateOnLocaleChange(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (title, body) in [
                      (l10n.withdrawalErasedHeading, l10n.withdrawalErased),
                      (l10n.withdrawalKeptHeading, l10n.withdrawalKept),
                    ])
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            heading(title),
                            // 箇条書きは、折り返した行を記号の後ろにそろえる
                            for (final line in body.split('\n'))
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(line.substring(0, 1)),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(line.substring(1).trim()),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: Spacing.sm),
                    Text(
                      l10n.withdrawalIrreversible,
                      style: theme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),
                    if (isAdmin)
                      Text(l10n.withdrawalAdmin)
                    else ...[
                      // サーバーが理由を返していない（code なし）場合は、結果が分からない
                      if (_error case final error?)
                        FormErrorText(
                          error.code == null
                              ? l10n.withdrawalUnknown
                              : error.message(l10n),
                        ),
                      PasswordField(
                        controller: _password,
                        label: l10n.password,
                        validator: (value) =>
                            validateLoginPassword(context.l10n, value),
                        autofillHint: AutofillHints.password,
                        onSubmitted: _submit,
                      ),
                      const SizedBox(height: Spacing.lg),
                      SubmitButton(
                        label: l10n.withdrawalOk,
                        busy: _sending,
                        onPressed: _submit,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
