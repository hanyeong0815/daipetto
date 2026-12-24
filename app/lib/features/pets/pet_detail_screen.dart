import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/date/due_label.dart';
import '../../core/date/jst.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/pet_tag.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/snack.dart';
import '../notifications/notification_api.dart';
import '../vaccinations/vaccination_api.dart';
import 'pet_api.dart';
import 'pet_format.dart';
import '../../core/l10n.dart';

class PetDetailScreen extends ConsumerStatefulWidget {
  const PetDetailScreen({super.key, required this.petId});

  final int petId;

  @override
  ConsumerState<PetDetailScreen> createState() => _PetDetailScreenState();
}

class _PetDetailScreenState extends ConsumerState<PetDetailScreen> {
  bool _deleting = false;
  bool _hidden = false;

  Future<void> _delete(Pet pet) async {
    final confirmed = await showConfirmDialog(
      context,
      title: context.l10n.deletePetTitle(pet.name),
      message: context.l10n.deletePetMessage,
      okLabel: context.l10n.deleteConfirmOk,
    );
    if (!confirmed || !mounted || _deleting) return;
    setState(() => _deleting = true);
    try {
      await ref.read(apiClientProvider).deletePet(widget.petId);
      if (mounted) _backToList(context.l10n.petDeleted);
    } catch (e) {
      if (!mounted) return;
      final error = ApiException.from(e);
      if (error.status == 404 || error.status == 409) {
        _backToList(error.message(context.l10n));
      } else {
        setState(() => _deleting = false);
        showSnack(context, error.message(context.l10n));
      }
    }
  }

  // 削除したペットは取り直さないので、petProvider は無効化しない
  void _backToList(String message) {
    ref.invalidate(petsProvider);
    ref.invalidate(notificationsProvider);
    showSnack(context, message);
    context.go('/pets');
  }

  @override
  Widget build(BuildContext context) {
    final petId = widget.petId;
    final value = ref.watch(petProvider(petId));
    _hidden = hidesData(value, wasHidden: _hidden);
    final pet = _hidden ? null : value.value;
    // 削除中は戻れないようにして、完了後に必ず一覧を更新する
    return PopScope(
      canPop: !_deleting,
      child: Scaffold(
        appBar: AppBar(
          title: Text(pet?.name ?? context.l10n.petDetail),
          actions: [
            if (pet != null)
              IconButton(
                tooltip: context.l10n.editPet,
                icon: const Icon(Icons.edit_outlined),
                onPressed: _deleting
                    ? null
                    : () => context.push('/pets/$petId/edit'),
              ),
          ],
        ),
        body: SafeArea(
          child: AsyncStateView(
            value: value,
            onRefresh: () {
              ref.invalidate(vaccinationsProvider(petId));
              return ref.refresh(petProvider(petId).future);
            },
            builder: _content,
          ),
        ),
      ),
    );
  }

  Widget _content(Pet pet) {
    final l10n = context.l10n;
    final birthDate = pet.birthDate;
    final age = birthDate == null ? null : ageLabel(l10n, birthDate);
    final weight = pet.weight;
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PetTag(pet.name, size: 72),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Text(
                  [
                    pet.type.label(l10n),
                    ?pet.breed,
                    ?age,
                  ].join(l10n.listSeparator),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.xs),
          for (final (icon, label, path) in [
            (Icons.monitor_heart_outlined, l10n.healthRecords, 'health'),
            (Icons.show_chart, l10n.analysis, 'analysis'),
          ])
            AppCard(
              onTap: () => context.push('/pets/${widget.petId}/$path'),
              child: Row(
                children: [
                  Icon(icon),
                  const SizedBox(width: Spacing.sm),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          _UpcomingVaccinations(widget.petId),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (label, value) in [
                  (l10n.name, pet.name),
                  (l10n.petType, pet.type.label(l10n)),
                  (l10n.breed, pet.breed),
                  (l10n.birthDate, birthDate),
                  (l10n.age, age),
                  (
                    l10n.gender,
                    pet.gender?.label(l10n) ??
                        (pet.rawGender == null ? null : l10n.unset),
                  ),
                  (
                    l10n.weight,
                    weight == null ? null : '${formatWeight(weight)} kg',
                  ),
                  (l10n.neutering, pet.neutered ? l10n.done : l10n.notDone),
                  (l10n.microchip, pet.microchipNumber),
                ])
                  _Field(label, value ?? l10n.notRegistered),
              ],
            ),
          ),
          const SizedBox(height: Spacing.md),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(48, 48),
            ),
            onPressed: _deleting ? null : () => _delete(pet),
            icon: const Icon(Icons.delete_outline),
            label: Text(_deleting ? l10n.deleting : l10n.deletePet),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        // 文字を大きくすると横に並ばないので、折り返して縦に並べる
        child: Wrap(
          spacing: Spacing.md,
          children: [
            SizedBox(
              width: 132,
              child: Text(
                label,
                style: text.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(value, style: text.bodyLarge),
          ],
        ),
      ),
    );
  }
}

/// 予定（SCHEDULED）を近い順に3件まで。API は予定日の昇順で返す。
class _UpcomingVaccinations extends ConsumerWidget {
  const _UpcomingVaccinations(this.petId);

  final int petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final children = ref
        .watch(vaccinationsProvider(petId))
        .when<List<Widget>>(
          loading: () => [Text(l10n.loadingText)],
          error: (_, _) => [
            Text(l10n.vaccinationsFetchFailed),
            TextButton(
              onPressed: () => ref.invalidate(vaccinationsProvider(petId)),
              child: Text(l10n.retry),
            ),
          ],
          data: (all) {
            final upcoming = all
                .where((v) => v.status == VaccinationStatus.scheduled)
                .take(3);
            return [
              if (upcoming.isEmpty) Text(l10n.noUpcoming),
              for (final v in upcoming)
                Text(
                  l10n.upcomingLine(
                    v.vaccineName,
                    v.scheduledDate,
                    dueLabel(l10n, daysUntil(v.scheduledDate)),
                  ),
                ),
            ];
          },
        );
    return AppCard(
      onTap: () => context.push('/pets/$petId/vaccinations'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.vaccines_outlined),
              const SizedBox(width: Spacing.sm),
              Expanded(
                child: Text(
                  l10n.vaccinationSchedule,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
          Padding(
            // 見出しの文字の左端にそろえる（アイコン24 + 間隔）
            padding: const EdgeInsets.only(left: 24 + Spacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}
