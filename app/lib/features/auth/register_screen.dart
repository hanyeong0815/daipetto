import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/snack.dart';
import 'auth_api.dart';
import 'auth_form.dart';
import 'validators.dart';
import '../../core/l10n.dart';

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
  bool _age = false;
  bool _terms = false;
  bool _privacy = false;
  LocalizedText? _error;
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
    if (!_age || !_terms || !_privacy) {
      setState(() => _error = (l10n) => l10n.agreeRequired);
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
      showSnack(context, context.l10n.registered);
      context.go('/login');
    } on ApiException catch (e) {
      // 入力エラーやメール重複はサーバーの理由を示す
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    formKey: _formKey,
    children: [
      if (_error != null) FormErrorText(_error!(context.l10n)),
      TextFormField(
        controller: _email,
        validator: (value) => validateEmail(context.l10n, value),
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        autofillHints: const [AutofillHints.email],
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(labelText: context.l10n.email),
      ),
      const SizedBox(height: Spacing.md),
      PasswordField(
        controller: _password,
        label: context.l10n.password,
        helper: context.l10n.passwordHelper,
        validator: (value) => validateNewPassword(context.l10n, value),
        autofillHint: AutofillHints.newPassword,
        textInputAction: TextInputAction.next,
      ),
      const SizedBox(height: Spacing.md),
      PasswordField(
        controller: _confirm,
        label: context.l10n.passwordConfirm,
        validator: (value) =>
            value == _password.text ? null : context.l10n.passwordMismatch,
        autofillHint: AutofillHints.newPassword,
        textInputAction: TextInputAction.next,
      ),
      const SizedBox(height: Spacing.md),
      TextFormField(
        controller: _nickname,
        validator: (value) => validateNickname(context.l10n, value),
        autofillHints: const [AutofillHints.nickname],
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _submit(),
        decoration: InputDecoration(labelText: context.l10n.nickname),
      ),
      const SizedBox(height: Spacing.md),
      CheckboxListTile(
        title: Text(context.l10n.confirmAge),
        value: _age,
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: (value) => setState(() => _age = value ?? false),
      ),
      CheckboxListTile(
        title: Text(context.l10n.agreeTerms),
        value: _terms,
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: (value) => setState(() => _terms = value ?? false),
      ),
      _legalLink(context.l10n.readTerms, '/terms'),
      CheckboxListTile(
        title: Text(context.l10n.confirmPrivacy),
        value: _privacy,
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: (value) => setState(() => _privacy = value ?? false),
      ),
      _legalLink(context.l10n.readPrivacy, '/privacy'),
      const SizedBox(height: Spacing.md),
      SubmitButton(
        label: context.l10n.registerSubmit,
        busy: _busy,
        onPressed: _submit,
      ),
      const SizedBox(height: Spacing.md),
      TextButton(
        onPressed: () => context.go('/login'),
        child: Text(context.l10n.backToLogin),
      ),
    ],
  );

  Widget _legalLink(String label, String path) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(onPressed: () => context.push(path), child: Text(label)),
  );
}
