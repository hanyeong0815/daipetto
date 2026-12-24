import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_state_view.dart';
import 'pet_api.dart';
import 'pet_format.dart';

class PetListScreen extends ConsumerWidget {
  const PetListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('マイペット')),
    floatingActionButton: FloatingActionButton(
      tooltip: 'ペット登録',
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
              const Text('ペットが登録されていません。', textAlign: TextAlign.center),
              const SizedBox(height: Spacing.md),
              FilledButton(
                onPressed: () => context.push('/pets/new'),
                child: const Text('ペットを登録する'),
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
    return AppCard(
      onTap: () => context.push('/pets/${pet.id}'),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pet.name, style: text.titleMedium),
                Text(
                  [pet.type.label, pet.breed ?? '品種未登録'].join(' ・ '),
                  style: text.bodyMedium,
                ),
                Text(
                  '体重: ${weight == null ? '未登録' : '${formatWeight(weight)} kg'}',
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
