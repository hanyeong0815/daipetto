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
  bool _consentMissing = false;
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
    if (_busy) return;
    // 入力欄の誤りは画面外のことがあるので、未確認の項目も同時に示す
    final valid = _formKey.currentState!.validate();
    final missing = !_age || !_terms || !_privacy;
    if (!valid || missing) {
      setState(() {
        if (missing) _error = null;
        _consentMissing = missing;
      });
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
    title: context.l10n.signUpTitle,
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
      _consent(context.l10n.confirmAge, _age, (value) => _age = value),
      _consent(
        context.l10n.agreeTerms,
        _terms,
        (value) => _terms = value,
        linkLabel: context.l10n.readTerms,
        path: '/terms',
      ),
      _consent(
        context.l10n.confirmPrivacy,
        _privacy,
        (value) => _privacy = value,
        linkLabel: context.l10n.readPrivacy,
        path: '/privacy',
      ),
      const SizedBox(height: Spacing.xs),
      if (_consentMissing) FormErrorText(context.l10n.agreeRequired),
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

  /// 確認1件分の枠。全文を読むボタンは、確認する内容と同じ枠に置く。
  Widget _consent(
    String label,
    bool value,
    void Function(bool value) onChanged, {
    String? linkLabel,
    String? path,
  }) {
    final colors = Theme.of(context).colorScheme;
    final missing = _consentMissing && !value;
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.sm),
      // 選択の前後で中身が動かないよう、枠の太さは変えない
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: missing
              ? colors.error
              : value
              ? colors.primary
              : colors.outline,
        ),
      ),
      child: Material(
        color: value
            ? colors.secondaryContainer
            : colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckboxListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              horizontalTitleGap: 0,
              title: Text(
                label,
                // 改行を防ぐ文字（U+2060）は読み上げに渡さない
                semanticsLabel: label.replaceAll('\u2060', ''),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              value: value,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (value) => setState(() {
                onChanged(value ?? false);
                if (_age && _terms && _privacy) _consentMissing = false;
              }),
            ),
            if (path != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: OutlinedButton.icon(
                  onPressed: () => context.push(path),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: colors.primary),
                  ),
                  icon: const Icon(Icons.article_outlined),
                  label: Text(linkLabel!),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
