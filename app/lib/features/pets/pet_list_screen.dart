import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/figure.dart';
import 'pet_face.dart';
import '../../core/widgets/async_state_view.dart';
import 'pet_api.dart';
import '../../core/l10n.dart';

class PetListScreen extends ConsumerWidget {
  const PetListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.myPets)),
    // ペットがいないときは、面の中の登録ボタンだけにする
    floatingActionButton: ref.watch(petsProvider).value?.isEmpty ?? false
        ? null
        : FloatingActionButton(
            tooltip: context.l10n.petNewTitle,
            onPressed: () => context.push('/pets/new'),
            child: const Icon(Icons.add),
          ),
    body: SafeArea(
      child: AsyncStateView(
        value: ref.watch(petsProvider),
        onRefresh: () => ref.refresh(petsProvider.future),
        builder: (pets) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          // 最後の行が追加ボタンに隠れないようにする
          padding: const EdgeInsets.fromLTRB(
            Spacing.md,
            Spacing.md,
            Spacing.md,
            96,
          ),
          children: [
            if (pets.isEmpty) NoPetsCard(context.l10n.noPets),
            for (final pet in pets) _PetCard(pet),
          ],
        ),
      ),
    ),
  );
}

class _PetCard extends StatelessWidget {
  const _PetCard(this.pet);

  final PetSummary pet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final l10n = context.l10n;
    return AppCard(
      onTap: () => context.push('/pets/${pet.id}'),
      child: Beside(
        leading: PetFace(pet.type, size: 88),
        tappable: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pet.name, style: theme.textTheme.titleLarge),
            Text(
              [
                pet.type.label(l10n),
                pet.breed ?? l10n.breedUnregistered,
              ].join(' ${l10n.listSeparator} '),
              style: muted,
            ),
          ],
        ),
      ),
    );
  }
}
