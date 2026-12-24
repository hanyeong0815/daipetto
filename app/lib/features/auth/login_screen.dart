import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import 'auth_form.dart';
import 'validators.dart';
import '../../core/l10n.dart';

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
  ApiException? _error;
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
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = ref.watch(sessionProvider);
    // AUTH-002（利用停止）などはサーバーの理由を出す
    final error = switch (_error) {
      null => session.message(l10n),
      ApiException(status: 401) => l10n.loginFailed,
      final e => e.message(l10n),
    };
    return AuthScaffold(
      formKey: _formKey,
      children: [
        if (error != null)
          FormErrorText(
            error,
            isError: _error != null || session.cause != SessionNotice.withdrawn,
          ),
        TextFormField(
          controller: _email,
          validator: (value) => validateEmail(context.l10n, value),
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: l10n.email),
        ),
        const SizedBox(height: Spacing.md),
        PasswordField(
          controller: _password,
          label: l10n.password,
          validator: (value) => validateLoginPassword(context.l10n, value),
          autofillHint: AutofillHints.password,
          onSubmitted: _submit,
        ),
        const SizedBox(height: Spacing.lg),
        SubmitButton(label: l10n.login, busy: _busy, onPressed: _submit),
        const SizedBox(height: Spacing.md),
        TextButton(
          onPressed: () => context.push('/register'),
          child: Text(l10n.toRegister, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
