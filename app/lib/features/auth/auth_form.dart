import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/l10n.dart';
import '../../core/widgets/app_card.dart';
import '../pets/pet_api.dart';
import '../pets/pet_face.dart';
import '../../core/widgets/revalidate_on_locale_change.dart';

/// ログイン・会員登録で共通の枠。キーボード表示中もスクロールできる。
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.formKey,
    required this.children,
    this.title,
  });

  /// 指定すると、アプリ名の代わりに画面の名前を出し、絵を小さくする。
  final String? title;

  final GlobalKey<FormState> formKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.md),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Form(
                key: formKey,
                child: RevalidateOnLocaleChange(
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.end,
                          spacing: Spacing.sm,
                          children: [
                            PetFace(PetType.cat, size: title == null ? 64 : 44),
                            PetFace(PetType.dog, size: title == null ? 88 : 56),
                            PetFace(
                              PetType.rabbit,
                              size: title == null ? 64 : 44,
                            ),
                          ],
                        ),
                        const SizedBox(height: Spacing.sm),
                        if (title != null)
                          Semantics(
                            header: true,
                            child: Text(
                              title!,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall,
                            ),
                          )
                        else ...[
                          // 文字を大きくしても、アプリ名の途中で折り返さない
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Daipetto',
                              style: theme.textTheme.headlineLarge?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          Text(
                            context.l10n.tagline,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge,
                          ),
                        ],
                        const SizedBox(height: Spacing.lg),
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: children,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 表示・非表示を切り替えられるパスワード欄。
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.helper,
    required this.validator,
    required this.autofillHint,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;
  final FormFieldValidator<String> validator;
  final String autofillHint;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    validator: widget.validator,
    obscureText: !_visible,
    autocorrect: false,
    enableSuggestions: false,
    autofillHints: [widget.autofillHint],
    textInputAction: widget.textInputAction,
    onFieldSubmitted: (_) => widget.onSubmitted?.call(),
    decoration: InputDecoration(
      labelText: widget.label,
      helperText: widget.helper,
      suffixIcon: IconButton(
        tooltip: _visible
            ? context.l10n.hidePassword
            : context.l10n.showPassword,
        icon: Icon(_visible ? Icons.visibility : Icons.visibility_off),
        onPressed: () => setState(() => _visible = !_visible),
      ),
    ),
  );
}

/// フォームのエラー表示。読み上げ対象。[isError] が false ならお知らせの色にする。
class FormErrorText extends StatelessWidget {
  const FormErrorText(this.message, {super.key, this.isError = true});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: Spacing.md),
        padding: const EdgeInsets.all(Spacing.sm),
        decoration: BoxDecoration(
          color: isError ? colors.errorContainer : colors.secondaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          message,
          style: TextStyle(
            color: isError ? colors.onErrorContainer : colors.onSurface,
          ),
        ),
      ),
    );
  }
}

/// 送信中は押せず、進行表示になるボタン。
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy ? null : onPressed,
    child: busy
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: context.l10n.sending,
            ),
          )
        : Text(label),
  );
}
