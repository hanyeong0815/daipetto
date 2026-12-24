import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/date/due_label.dart';
import '../../core/date/jst.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/account_menu.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_state_view.dart';

import '../health/health_record_api.dart';
import '../notifications/notification_api.dart';
import '../pets/pet_api.dart';
import '../pets/pet_format.dart';
import '../vaccinations/vaccination_api.dart';
import '../../core/l10n.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  // ホームはタブを切り替えても残るので、復帰時の再取得はここでまとめて行う
  late final _lifecycle = AppLifecycleListener(onResume: _resume);

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _resume() {
    _invalidate();
    // 取り直すと画面も作り直されるので、日付が変わっていれば「あとN日」も変わる
    ref.invalidate(petsProvider);
  }

  void _invalidate() {
    ref.invalidate(notificationsProvider);
    ref.invalidate(vaccinationsProvider);
    ref.invalidate(healthRecordsProvider);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.l10n.navHome),
      actions: const [AccountMenu()],
    ),
    body: SafeArea(
      child: AsyncStateView(
        value: ref.watch(petsProvider),
        onRefresh: () {
          _invalidate();
          return ref.refresh(petsProvider.future);
        },
        builder: (pets) => _HomeBody(pets: pets),
      ),
    ),
  );
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody({required this.pets});

  final List<PetSummary> pets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final nickname = ref.watch(sessionProvider.select((s) => s.user?.nickname));
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: Spacing.md, bottom: Spacing.xs),
      child: Semantics(
        header: true,
        child: Text(text, style: theme.titleMedium),
      ),
    );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Spacing.md),
      children: [
        Text(
          l10n.greeting(nickname ?? l10n.ownerFallback),
          style: theme.headlineSmall,
        ),
        const SizedBox(height: Spacing.sm),
        const _UnreadCard(),
        if (pets.isEmpty) ...[
          const SizedBox(height: Spacing.lg),
          Text(l10n.appIntro),
          const SizedBox(height: Spacing.md),
          FilledButton.icon(
            onPressed: () => context.push('/pets/new'),
            icon: const Icon(Icons.add),
            label: Text(l10n.registerPet),
          ),
        ] else ...[
          heading(l10n.vaccinationSchedule),
          ..._vaccinations(context, ref),
          heading(l10n.healthSummaryHeading),
          _HealthSummary(pets: pets),
          heading(l10n.myPets),
          for (final pet in pets)
            AppCard(
              onTap: () => context.push('/pets/${pet.id}'),
              child: Row(
                children: [
                  const Icon(Icons.pets),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(pet.name, style: theme.titleMedium),
                        Text(
                          [
                            pet.type.label(l10n),
                            if (pet.weight != null)
                              '${formatWeight(pet.weight!)} kg',
                          ].join(l10n.listSeparator),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
        ],
      ],
    );
  }

  List<Widget> _vaccinations(BuildContext context, WidgetRef ref) {
    // ペットごとの取得は並列。失敗したペットがあっても他は表示する
    final results = [
      for (final pet in pets)
        (pet: pet, value: ref.watch(vaccinationsProvider(pet.id))),
    ];
    final loading = results.any((r) => r.value.isLoading);
    final failed = [
      for (final r in results)
        if (r.value.hasError && !r.value.isLoading)
          (id: r.pet.id, error: r.value.error!),
    ];
    final items =
        [
          for (final r in results)
            for (final v in r.value.value ?? const <Vaccination>[])
              if (v.status == VaccinationStatus.scheduled)
                (pet: r.pet, vaccination: v),
        ]..sort(
          (a, b) => a.vaccination.scheduledDate.compareTo(
            b.vaccination.scheduledDate,
          ),
        );
    final error = Theme.of(context).colorScheme.error;
    final l10n = context.l10n;

    return [
      if (failed.isNotEmpty)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.vaccinationsPartialFailure),
              Text(errorMessage(l10n, failed.first.error)),
              TextButton(
                onPressed: () {
                  for (final f in failed) {
                    ref.invalidate(vaccinationsProvider(f.id));
                  }
                },
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      for (final (:pet, :vaccination) in items)
        AppCard(
          onTap: () => context.push('/pets/${pet.id}/vaccinations'),
          child: Builder(
            builder: (context) {
              final days = daysUntil(vaccination.scheduledDate);
              return Row(
                children: [
                  Icon(
                    days < 0 ? Icons.warning_amber : Icons.vaccines,
                    color: days < 0 ? error : null,
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dueLabel(l10n, days),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: days < 0 ? error : null,
                          ),
                        ),
                        Text(
                          l10n.petVaccine(pet.name, vaccination.vaccineName),
                        ),
                        Text(l10n.plannedDate(vaccination.scheduledDate)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              );
            },
          ),
        ),
      if (loading)
        Center(
          child: CircularProgressIndicator(
            semanticsLabel: l10n.loadingVaccinations,
          ),
        )
      else if (items.isEmpty && failed.isEmpty)
        Text(l10n.noVaccinations),
    ];
  }
}

/// ペットごとの最新の体重と症状。多頭でも長くならないように最初は3匹まで。
class _HealthSummary extends ConsumerStatefulWidget {
  const _HealthSummary({required this.pets});

  final List<PetSummary> pets;

  @override
  ConsumerState<_HealthSummary> createState() => _HealthSummaryState();
}

class _HealthSummaryState extends ConsumerState<_HealthSummary> {
  static const _limit = 3;
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final rest = widget.pets.length - _limit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final pet in _showAll ? widget.pets : widget.pets.take(_limit))
          _card(pet),
        if (!_showAll && rest > 0)
          TextButton(
            onPressed: () => setState(() => _showAll = true),
            child: Text(context.l10n.showMorePets(rest)),
          ),
      ],
    );
  }

  Widget _card(PetSummary pet) {
    final value = ref.watch(healthRecordsProvider(pet.id));
    final records = value.value;
    final failed = value.hasError && !value.isLoading;
    final l10n = context.l10n;
    return AppCard(
      onTap: () => context.push('/pets/${pet.id}/health'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(pet.name, style: Theme.of(context).textTheme.titleSmall),
          if (records != null) ..._summary(records),
          if (failed) ...[
            Text(l10n.healthLoadFailed(errorMessage(l10n, value.error!))),
            TextButton(
              onPressed: () => ref.invalidate(healthRecordsProvider(pet.id)),
              child: Text(l10n.retry),
            ),
          ] else if (records == null)
            LinearProgressIndicator(semanticsLabel: l10n.loadingHealth),
        ],
      ),
    );
  }

  /// [records] は新しい順（[healthRecordsProvider]）。
  List<Widget> _summary(List<HealthRecord> records) {
    final l10n = context.l10n;
    if (records.isEmpty) return [Text(l10n.noHealthSummary)];
    final weighed = records.where((r) => r.weight != null).take(2).toList();
    final symptom = records
        .where((r) => r.symptom?.trim().isNotEmpty ?? false)
        .firstOrNull;
    String? change;
    if (weighed.length == 2) {
      final diff = double.parse(
        (weighed[0].weight! - weighed[1].weight!).toStringAsFixed(2),
      );
      change = diff == 0
          ? l10n.noChange
          : l10n.weightDiff('${diff > 0 ? '+' : ''}${formatWeight(diff)} kg');
    }
    return [
      if (weighed.isEmpty)
        Text(l10n.noWeightRecord)
      else
        Text(
          l10n.weightOn(
            '${formatWeight(weighed[0].weight!)} kg',
            weighed[0].recordedDate,
          ),
        ),
      if (change != null) Text(change),
      if (symptom != null)
        Text(
          l10n.symptomOn(symptom.symptom!, symptom.recordedDate),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
    ];
  }
}

class _UnreadCard extends ConsumerWidget {
  const _UnreadCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(notificationsProvider);
    final failed = value.hasError && !value.isLoading && !value.hasValue;
    final unread = value.value?.where((n) => !n.isRead).length;
    final l10n = context.l10n;
    return AppCard(
      onTap: failed
          ? () => ref.invalidate(notificationsProvider)
          : () => context.go('/notifications'),
      child: Row(
        children: [
          const Icon(Icons.notifications_outlined),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Text(
              failed
                  ? l10n.unreadLoadFailed(errorMessage(l10n, value.error!))
                  : unread == null
                  ? l10n.checkingNotifications
                  : l10n.unreadCount(unread),
            ),
          ),
        ],
      ),
    );
  }
}
