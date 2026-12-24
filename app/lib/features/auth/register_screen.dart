import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/snack.dart';
import 'auth_api.dart';
import 'auth_form.dart';
import 'validators.dart';

// SC-002 会員登録
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _nickname = TextEditingController();
  bool _terms = false;
  bool _privacy = false;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    if (!_terms || !_privacy) {
      setState(() => _error = '必須項目に同意してください。');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authApiProvider)
          .register(
            email: _email.text.trim(),
            password: _password.text,
            nickname: _nickname.text,
          );
      if (!mounted) return;
      showSnack(context, '会員登録が完了しました。ログインしてください。');
      context.go('/login');
    } on ApiException catch (e) {
      // 入力エラーやメール重複はサーバーの文言で理由を示す
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    formKey: _formKey,
    children: [
      if (_error != null) FormErrorText(_error!),
      TextFormField(
        controller: _email,
        validator: validateEmail,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        autofillHints: const [AutofillHints.email],
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(labelText: 'メールアドレス'),
      ),
      const SizedBox(height: Spacing.md),
      PasswordField(
        controller: _password,
        label: 'パスワード',
        helper: '英字と数字を含む8文字以上',
        validator: validateNewPassword,
        autofillHint: AutofillHints.newPassword,
        textInputAction: TextInputAction.next,
      ),
      const SizedBox(height: Spacing.md),
      PasswordField(
        controller: _confirm,
        label: 'パスワード確認',
        validator: (value) => value == _password.text ? null : 'パスワードが一致しません。',
        autofillHint: AutofillHints.newPassword,
        textInputAction: TextInputAction.next,
      ),
      const SizedBox(height: Spacing.md),
      TextFormField(
        controller: _nickname,
        validator: validateNickname,
        autofillHints: const [AutofillHints.nickname],
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _submit(),
        decoration: const InputDecoration(labelText: 'ニックネーム'),
      ),
      const SizedBox(height: Spacing.md),
      CheckboxListTile(
        title: const Text('利用規約への同意（必須）'),
        value: _terms,
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: (value) => setState(() => _terms = value ?? false),
      ),
      _legalLink('利用規約を読む', '/terms'),
      CheckboxListTile(
        title: const Text('プライバシーポリシーへの同意（必須）'),
        value: _privacy,
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: (value) => setState(() => _privacy = value ?? false),
      ),
      _legalLink('プライバシーポリシーを読む', '/privacy'),
      const SizedBox(height: Spacing.md),
      SubmitButton(label: '会員登録を完了する', busy: _busy, onPressed: _submit),
      const SizedBox(height: Spacing.md),
      TextButton(
        onPressed: () => context.go('/login'),
        child: const Text('ログインに戻る'),
      ),
    ],
  );

  Widget _legalLink(String label, String path) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(onPressed: () => context.push(path), child: Text(label)),
  );
}
