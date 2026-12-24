import 'package:flutter/widgets.dart';

/// 言語が切り替わったら、入力エラーを表示中の欄だけを検証し直す。
/// （Form はエラーの文言を保持するので、そのままだと前の言語で残る）
class RevalidateOnLocaleChange extends StatefulWidget {
  const RevalidateOnLocaleChange({super.key, required this.child});

  final Widget child;

  @override
  State<RevalidateOnLocaleChange> createState() =>
      _RevalidateOnLocaleChangeState();
}

class _RevalidateOnLocaleChangeState extends State<RevalidateOnLocaleChange> {
  Locale? _locale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (_locale != null && _locale != locale) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.visitChildElements(_revalidate);
      });
    }
    _locale = locale;
  }

  void _revalidate(Element element) {
    if (element is StatefulElement) {
      if (element.state case final FormFieldState<Object?> field
          when field.hasError) {
        field.validate();
      }
    }
    element.visitChildElements(_revalidate);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
