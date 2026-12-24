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
import '../../core/widgets/date_stamp.dart';
import '../../core/widgets/figure.dart';
import '../analysis/analysis_api.dart';
import '../analysis/weight_chart.dart';
import '../health/health_record_api.dart';
import '../notifications/notification_api.dart';
import '../pets/pet_api.dart';
import '../pets/pet_face.dart';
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
    // 分析の残り日数・対象期間はサーバーの今日で決まる。開いていなければ通信しない
    ref.invalidate(weightTrendProvider);
    ref.invalidate(healthScoreProvider);
    ref.invalidate(nextVaccinationsProvider);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        'Daipetto',
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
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

class _HomeBody extends ConsumerStatefulWidget {
  const _HomeBody({required this.pets});

  final List<PetSummary> pets;

  @override
  ConsumerState<_HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends ConsumerState<_HomeBody> {
  /// 体重と症状まで出すのは最初の3匹。多頭でも取得と画面が長くならないようにする。
  static const _limit = 3;

  List<PetSummary> get pets => widget.pets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final nickname = ref.watch(sessionProvider.select((s) => s.user?.nickname));
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: Spacing.md, bottom: Spacing.xs),
      child: Semantics(
        header: true,
        child: Text(text, style: theme.textTheme.titleLarge),
      ),
    );

    final rows = [
      Padding(
        padding: const EdgeInsets.only(bottom: Spacing.sm),
        child: Text(
          l10n.greeting(nickname ?? l10n.ownerFallback),
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      const _UnreadCard(),
      if (pets.isEmpty)
        NoPetsCard(l10n.appIntro)
      else ...[
        heading(l10n.vaccinationSchedule),
        ..._vaccinations(context, ref),
        heading(l10n.myPets),
        for (final (i, pet) in pets.indexed)
          i < _limit ? _pet(pet) : _compactPet(pet),
      ],
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: Spacing.md),
      children: [
        // まとめて包むと画面外の行まで作られるので、1行ずつ余白を付ける
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            child: row,
          ),
      ],
    );
  }

  /// 4匹目からの1行。健康記録は取得しない。
  Widget _compactPet(PetSummary pet) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: () => context.push('/pets/${pet.id}'),
      child: Row(
        children: [
          PetFace(pet.type, size: 48),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pet.name, style: theme.textTheme.titleMedium),
                Text(
                  pet.type.label(context.l10n),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }

  /// ペット1匹分のまとまり。上は詳細へ、下（体重と症状）は健康記録へ移る。
  Widget _pet(PetSummary pet) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final value = ref.watch(healthRecordsProvider(pet.id));
    final records = value.value;
    final failed = value.hasError && !value.isLoading;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => context.push('/pets/${pet.id}'),
            child: Padding(
              padding: const EdgeInsets.all(Spacing.md),
              child: Beside(
                leading: PetFace(pet.type),
                tappable: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pet.name, style: theme.textTheme.titleLarge),
                    Text(
                      [
                        pet.type.label(l10n),
                        ?pet.breed,
                      ].join(l10n.listSeparator),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          InkWell(
            onTap: () => context.push('/pets/${pet.id}/health'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.md,
                0,
                Spacing.md,
                Spacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (records != null) ..._summary(records),
                  if (failed) ...[
                    Text(
                      l10n.healthLoadFailed(errorMessage(l10n, value.error!)),
                    ),
                    TextButton(
                      style: inlineButtonStyle,
                      onPressed: () =>
                          ref.invalidate(healthRecordsProvider(pet.id)),
                      child: Text(l10n.retry),
                    ),
                  ] else if (records == null)
                    LinearProgressIndicator(semanticsLabel: l10n.loadingHealth),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// [records] は新しい順（[healthRecordsProvider]）。
  List<Widget> _summary(List<HealthRecord> records) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    if (records.isEmpty) return [Text(l10n.noHealthSummary, style: muted)];
    final weighed = records.where((r) => r.weight != null).take(2).toList();
    final history = weightHistory(records);
    final symptom = records
        .where((r) => r.symptom?.trim().isNotEmpty ?? false)
        .firstOrNull;
    String? change;
    IconData? arrow;
    if (weighed.length > 1) {
      final diff = double.parse(
        (weighed[0].weight! - weighed[1].weight!).toStringAsFixed(2),
      );
      change = diff == 0
          ? l10n.noChange
          : l10n.weightDiff('${diff > 0 ? '+' : ''}${weightText(diff)}');
      if (diff != 0) {
        arrow = diff > 0 ? Icons.arrow_upward : Icons.arrow_downward;
      }
    }
    return [
      if (weighed.isEmpty)
        Text(l10n.noWeightRecord, style: muted)
      else ...[
        // 文字を大きくすると、推移の線は下の段に回る
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Spacing.md,
            runSpacing: Spacing.xs,
            children: [
              Figure(
                displayWeight(weighed[0].weight!),
                kgUnit,
                style: theme.textTheme.displaySmall,
                semanticsLabel: l10n.weightColon(
                  weightText(weighed[0].weight!),
                ),
              ),
              if (weighed.length > 1)
                SizedBox(
                  width: 128,
                  height: 44,
                  child: WeightSparkline(points: history),
                ),
            ],
          ),
        ),
        const SizedBox(height: Spacing.xs),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Spacing.sm,
          runSpacing: Spacing.xs,
          children: [
            Text(weighed[0].recordedDate, style: muted),
            if (change != null) Pill(change, neutral: true, icon: arrow),
          ],
        ),
      ],
      if (symptom != null) ...[
        const SizedBox(height: Spacing.sm),
        Text(
          l10n.symptomOn(symptom.symptom!, symptom.recordedDate),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ];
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
                style: inlineButtonStyle,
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
              final theme = Theme.of(context);
              return Beside(
                leading: DateStamp(
                  vaccination.scheduledDate,
                  overdue: days < 0,
                ),
                tappable: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Pill(dueLabel(l10n, days), alert: days < 0),
                    const SizedBox(height: 4),
                    Text(
                      l10n.petVaccine(pet.name, vaccination.vaccineName),
                      style: theme.textTheme.titleMedium,
                      // 日付はタイルで示すので、読み上げにだけ足す
                      semanticsLabel:
                          '${l10n.petVaccine(pet.name, vaccination.vaccineName)}'
                          '${l10n.listSeparator}'
                          '${l10n.plannedDate(vaccination.scheduledDate)}',
                    ),
                  ],
                ),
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

/// 未読の件数。未読があるときは色を付けて目立たせる。
class _UnreadCard extends ConsumerWidget {
  const _UnreadCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(notificationsProvider);
    final failed = value.hasError && !value.isLoading && !value.hasValue;
    final unread = value.value?.where((n) => !n.isRead).length;
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final active = (unread ?? 0) > 0;
    final color = active
        ? colors.onSecondaryContainer
        : colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.xs),
      child: Material(
        color: active
            ? colors.secondaryContainer
            : colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: failed
              ? () => ref.invalidate(notificationsProvider)
              : () => context.go('/notifications'),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md,
              vertical: Spacing.sm,
            ),
            child: Row(
              children: [
                Icon(
                  active
                      ? Icons.notifications_active
                      : Icons.notifications_outlined,
                  color: color,
                ),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: Text(
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: color),
                    failed
                        ? l10n.unreadLoadFailed(
                            errorMessage(l10n, value.error!),
                          )
                        : unread == null
                        ? l10n.checkingNotifications
                        : l10n.unreadCount(unread),
                  ),
                ),
                Icon(Icons.chevron_right, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
