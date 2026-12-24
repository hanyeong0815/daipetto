import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/date/due_label.dart';
import '../../core/date/jst.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/date_stamp.dart';
import '../../core/widgets/figure.dart';
import 'pet_face.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/snack.dart';
import '../notifications/notification_api.dart';
import '../vaccinations/vaccination_api.dart';
import '../analysis/analysis_api.dart';
import '../analysis/weight_chart.dart';
import '../health/health_record_api.dart';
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
    // 他の端末で削除されていたら、戻った先の一覧からも消す
    ref.listen(petProvider(petId), (_, next) {
      if (next.isLoading || !next.hasError) return;
      if (ApiException.from(next.error!).status == 404) {
        ref.invalidate(petsProvider);
      }
    });
    _hidden = hidesData(value, wasHidden: _hidden);
    final pet = _hidden ? null : value.value;
    // 削除中は戻れないようにして、完了後に必ず一覧を更新する
    return PopScope(
      canPop: !_deleting,
      child: Scaffold(
        appBar: AppBar(
          // 名前は本文の先頭に大きく出すので、ここには重ねない
          title: Text(context.l10n.petDetail),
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
              ref.invalidate(healthRecordsProvider(petId));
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
    final gender =
        pet.gender?.label(l10n) ?? (pet.rawGender == null ? null : l10n.unset);
    final header = [?pet.breed, ?gender, ?age];
    // 名前の下の行に出した値は繰り返さない。未登録の項目はここで示す
    final facts = [
      (l10n.petType, pet.type.label(l10n)),
      if (pet.breed == null) (l10n.breed, null),
      (l10n.birthDate, birthDate),
      if (gender == null) (l10n.gender, null),
      (l10n.neutering, pet.neutered ? l10n.done : l10n.notDone),
      (l10n.microchip, pet.microchipNumber),
    ];
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: PetFace(pet.type, size: 112)),
          const SizedBox(height: Spacing.xs),
          Text(
            pet.name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (header.isNotEmpty)
            Text(
              header.join(l10n.listSeparator),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: Spacing.md),
          _Entries(widget.petId),
          _UpcomingVaccinations(widget.petId),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Spacing.sm,
              children: [
                for (final (label, value) in facts)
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

/// 項目名と値の1行。入りきらないときは値を次の行へ送る。
class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Spacing.md,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}

/// 健康記録と分析への入口。同じ健康記録から、最新の体重と推移の線を出す。
class _Entries extends ConsumerWidget {
  const _Entries(this.petId);

  final int petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final value = ref.watch(healthRecordsProvider(petId));
    final records = value.value;
    final latest = records?.where((r) => r.weight != null).firstOrNull;
    final history = records == null
        ? const <WeightPoint>[]
        : weightHistory(records);

    Widget entry(String label, String path, List<Widget> children) => AppCard(
      onTap: () => context.push('/pets/$petId/$path'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
              const Icon(Icons.chevron_right),
            ],
          ),
          const SizedBox(height: Spacing.xs),
          ...children,
        ],
      ),
    );

    final health = entry(l10n.healthRecords, 'health', [
      if (value.hasError && !value.isLoading) ...[
        Text(l10n.healthLoadFailed(errorMessage(l10n, value.error!))),
        TextButton(
          style: inlineButtonStyle,
          onPressed: () => ref.invalidate(healthRecordsProvider(petId)),
          child: Text(l10n.retry),
        ),
      ] else if (records == null)
        LinearProgressIndicator(semanticsLabel: l10n.loadingHealth)
      else if (latest == null)
        Text(
          records.isEmpty ? l10n.noHealthSummary : l10n.noWeightRecord,
          style: muted,
        )
      else ...[
        Figure(
          displayWeight(latest.weight!),
          kgUnit,
          style: theme.textTheme.headlineSmall,
          semanticsLabel: l10n.weightColon(weightText(latest.weight!)),
        ),
        Text(latest.recordedDate, style: muted),
      ],
    ]);
    final analysis = entry(l10n.analysis, 'analysis', [
      if (history.length > 1)
        SizedBox(height: 48, child: WeightSparkline(points: history))
      else
        Icon(Icons.show_chart, color: theme.colorScheme.primary, size: 32),
    ]);

    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [health, analysis],
      );
    }
    // 中身の量が違っても高さをそろえる
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: health),
          const SizedBox(width: Spacing.sm),
          Expanded(child: analysis),
        ],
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
              style: inlineButtonStyle,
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
                Padding(
                  padding: const EdgeInsets.only(top: Spacing.sm),
                  child: Beside(
                    leading: DateStamp(
                      v.scheduledDate,
                      overdue: daysUntil(v.scheduledDate) < 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.vaccineName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(l10n.plannedDate(v.scheduledDate)),
                        const SizedBox(height: 4),
                        Pill(
                          dueLabel(l10n, daysUntil(v.scheduledDate)),
                          alert: daysUntil(v.scheduledDate) < 0,
                        ),
                      ],
                    ),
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
              Expanded(
                child: Text(
                  l10n.vaccinationSchedule,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
          const SizedBox(height: Spacing.sm),
          ...children,
        ],
      ),
    );
  }
}
