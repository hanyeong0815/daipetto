import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/pet_tag.dart';
import '../../core/widgets/async_state_view.dart';
import 'pet_api.dart';
import 'pet_format.dart';
import '../../core/l10n.dart';

class PetListScreen extends ConsumerWidget {
  const PetListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.myPets)),
    floatingActionButton: FloatingActionButton(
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
            if (pets.isEmpty) ...[
              Text(context.l10n.noPets, textAlign: TextAlign.center),
              const SizedBox(height: Spacing.md),
              FilledButton(
                onPressed: () => context.push('/pets/new'),
                child: Text(context.l10n.registerPet),
              ),
            ],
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
    final text = Theme.of(context).textTheme;
    final weight = pet.weight;
    final l10n = context.l10n;
    return AppCard(
      onTap: () => context.push('/pets/${pet.id}'),
      child: Row(
        children: [
          PetTag(pet.name, size: 56),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pet.name, style: text.titleMedium),
                Text(
                  [
                    pet.type.label(l10n),
                    pet.breed ?? l10n.breedUnregistered,
                  ].join(' ${l10n.listSeparator} '),
                  style: text.bodyMedium,
                ),
                Text(
                  l10n.weightColon(
                    weight == null
                        ? l10n.notRegistered
                        : '${formatWeight(weight)} kg',
                  ),
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
