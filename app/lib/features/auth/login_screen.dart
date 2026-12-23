import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import 'auth_form.dart';
import 'validators.dart';

// SC-001 ログイン
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .login(_email.text.trim(), _password.text);
      TextInput.finishAutofillContext();
    } on ApiException catch (e) {
      if (!mounted) return;
      // AUTH-002（利用停止）などはサーバーの文言をそのまま出す
      setState(
        () =>
            _error = e.status == 401 ? 'メールアドレスまたはパスワードが正しくありません。' : e.message,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notice = ref.watch(sessionProvider.select((s) => s.message));
    final error = _error ?? notice;
    return AuthScaffold(
      formKey: _formKey,
      children: [
        if (error != null)
          FormErrorText(
            error,
            isError: error != SessionController.withdrawnMessage,
          ),
        TextFormField(
          controller: _email,
          validator: validateEmail,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'メールアドレス'),
        ),
        const SizedBox(height: Spacing.md),
        PasswordField(
          controller: _password,
          label: 'パスワード',
          validator: validateLoginPassword,
          autofillHint: AutofillHints.password,
          onSubmitted: _submit,
        ),
        const SizedBox(height: Spacing.lg),
        SubmitButton(label: 'ログイン', busy: _busy, onPressed: _submit),
        const SizedBox(height: Spacing.md),
        TextButton(
          onPressed: () => context.push('/register'),
          child: const Text('アカウントをお持ちでない方は会員登録', textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
