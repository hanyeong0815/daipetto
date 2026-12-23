import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../auth/auth_form.dart';
import '../auth/validators.dart';

/// 退会。消す情報と残す情報を示し、パスワードと最後の確認を求める。
class WithdrawalScreen extends ConsumerStatefulWidget {
  const WithdrawalScreen({super.key});

  @override
  ConsumerState<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends ConsumerState<WithdrawalScreen> {
  /// 応答が無い・読めない場合は、サーバーで退会が済んだかどうか分からない。
  static const _unknownResult =
      '通信できず、退会できたか確認できませんでした。時間をおいてアプリを開き直し、ログインできるか確認してください。';

  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  String? _error;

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
      title: '退会しますか？',
      message: '退会は取り消せません。',
      okLabel: '退会する',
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
      // サーバーが理由を返した場合（code あり）はその文言を出す
      if (mounted) {
        setState(() => _error = e.code == null ? _unknownResult : e.message);
      }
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
        appBar: AppBar(title: const Text('退会')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.md),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading('消える情報'),
                  const Text(
                    '・メールアドレス、ニックネーム、パスワード\n'
                    '・ペットの名前、マイクロチップ番号\n'
                    '・健康記録の症状とメモ\n'
                    '・通知',
                  ),
                  const SizedBox(height: Spacing.lg),
                  heading('あなたと結び付かない形で残る情報'),
                  const Text(
                    '・ペットの種類、品種、生年月日、性別、体重、不妊・去勢手術の有無\n'
                    '・健康記録の日付と体重\n'
                    '・ワクチン接種の記録',
                  ),
                  const SizedBox(height: Spacing.lg),
                  const Text('退会は取り消せません。'),
                  const SizedBox(height: Spacing.lg),
                  if (isAdmin)
                    const Text(
                      'システム管理者は退会できません。先に、ほかの管理者に権限を一般ユーザーへ変更してもらってください。変更後は、もう一度ログインしてください。',
                    )
                  else ...[
                    if (_error != null) FormErrorText(_error!),
                    PasswordField(
                      controller: _password,
                      label: 'パスワード',
                      validator: validateLoginPassword,
                      autofillHint: AutofillHints.password,
                      onSubmitted: _submit,
                    ),
                    const SizedBox(height: Spacing.lg),
                    SubmitButton(
                      label: '退会する',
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
    );
  }
}
