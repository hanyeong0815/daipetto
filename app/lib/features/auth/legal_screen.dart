import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/bullet_text.dart';
import 'legal_text_ja.dart';
import 'legal_text_ko.dart';

/// 利用規約とプライバシーポリシー。
///
/// 下書き。［ ］の部分は、公開前に運営者が記入し、内容を確認する（TODO.md）。
class LegalScreen extends StatelessWidget {
  const LegalScreen.terms({super.key}) : isPrivacy = false;

  const LegalScreen.privacy({super.key}) : isPrivacy = true;

  final bool isPrivacy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final korean = l10n.localeName == 'ko';
    final sections = isPrivacy
        ? (korean ? koPrivacy : jaPrivacy)
        : (korean ? koTerms : jaTerms);
    return Scaffold(
      appBar: AppBar(title: Text(isPrivacy ? l10n.privacy : l10n.terms)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Spacing.md),
          children: [
            if (korean) ...[
              Text(koLegalNotice, style: theme.bodySmall),
              const SizedBox(height: Spacing.md),
            ],
            for (final (heading, body) in sections)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(heading, style: theme.titleMedium),
                    ),
                    const SizedBox(height: Spacing.sm),
                    BulletText(body, style: theme.bodyMedium),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
