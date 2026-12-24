import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import 'pet_api.dart';

/// 種類ごとの絵（assets/pets、Microsoft Fluent Emoji）を、種類ごとの淡い色のタイルに置く。
/// 種類は文章でも示すので読み上げない。
class PetFace extends StatelessWidget {
  const PetFace(this.type, {super.key, this.size = 64});

  final PetType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (light, dark) = switch (type) {
      PetType.dog => (const Color(0xFFFFE8C7), const Color(0xFF4A3A22)),
      PetType.cat => (const Color(0xFFFFE0D6), const Color(0xFF4A2F28)),
      PetType.rabbit => (const Color(0xFFF3E0F2), const Color(0xFF43304A)),
      PetType.hamster => (const Color(0xFFFCEFC0), const Color(0xFF45401F)),
      PetType.bird => (const Color(0xFFD7EBFA), const Color(0xFF243D4F)),
      // 足あとの絵は暗い色なので、暗い画面でも明るいタイルにする
      PetType.other => (const Color(0xFFDDEFDC), const Color(0xFFA9C9AB)),
    };
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.1),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.light
              ? light
              : dark,
          borderRadius: BorderRadius.circular(size * 0.32),
        ),
        child: Image.asset(
          'assets/pets/${type.name}.png',
          cacheWidth: pixels > 256 ? null : pixels,
        ),
      ),
    );
  }
}

/// ペットがいないときの面。ホームとペット一覧で使う。
class NoPetsCard extends StatelessWidget {
  const NoPetsCard(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(Spacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: Spacing.sm,
          children: [
            PetFace(PetType.cat, size: 72),
            PetFace(PetType.dog, size: 72),
            PetFace(PetType.rabbit, size: 72),
          ],
        ),
        const SizedBox(height: Spacing.lg),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: Spacing.lg),
        FilledButton.icon(
          onPressed: () => context.push('/pets/new'),
          icon: const Icon(Icons.add),
          label: Text(context.l10n.registerPet),
        ),
      ],
    ),
  );
}
