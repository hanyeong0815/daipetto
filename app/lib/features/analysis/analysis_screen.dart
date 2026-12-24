import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/date/due_label.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../pets/pet_format.dart';
import 'analysis_api.dart';

import 'weight_chart.dart';
import '../../core/l10n.dart';

class AnalysisScreen extends ConsumerWidget {
  const AnalysisScreen({super.key, required this.petId});

  final int petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.analysis)),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          try {
            await Future.wait([
              ref.refresh(weightTrendProvider(petId).future),
              ref.refresh(healthScoreProvider(petId).future),
              ref.refresh(nextVaccinationsProvider(petId).future),
            ]);
          } catch (_) {
            // 失敗は各セクションに表示される
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(Spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.l10n.analysisDisclaimer),
              _Section(
                title: context.l10n.weightTrend,
                value: ref.watch(weightTrendProvider(petId)),
                onRetry: () => ref.invalidate(weightTrendProvider(petId)),
                builder: (trend) => _weight(context, trend),
              ),
              _Section(
                title: context.l10n.healthScore,
                value: ref.watch(healthScoreProvider(petId)),
                onRetry: () => ref.invalidate(healthScoreProvider(petId)),
                builder: (score) => _score(context, score),
              ),
              _Section(
                title: context.l10n.vaccinationSchedule,
                value: ref.watch(nextVaccinationsProvider(petId)),
                onRetry: () => ref.invalidate(nextVaccinationsProvider(petId)),
                builder: (items) => _vaccinations(context, items),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _weight(BuildContext context, WeightTrend trend) {
    final l10n = context.l10n;
    if (trend.points.isEmpty) {
      return Column(
        children: [
          Text(l10n.noWeightData),
          TextButton(
            onPressed: () => context.push('/pets/$petId/health'),
            child: Text(l10n.addHealthRecord),
          ),
        ],
      );
    }
    String signed(double v) => v > 0 ? '+$v' : '$v';
    String kg(double v) => '${formatWeight(v)} kg';
    final change = trend.change;
    final rate = trend.changeRate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (trend.latest != null)
          Text(
            l10n.latestWeight(kg(trend.latest!)),
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: Theme.of(context).colorScheme.primary),
          ),
        if (change != null)
          Text(l10n.weightChange('${change > 0 ? '+' : ''}${kg(change)}')),
        Text(
          rate == null ? l10n.rateUnavailable : l10n.changeRate(signed(rate)),
        ),
        const SizedBox(height: Spacing.sm),
        WeightChart(points: trend.points),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(l10n.recordList(trend.points.length)),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final p in trend.points.reversed)
              Text(l10n.dateAndWeight(p.date, kg(p.weight))),
          ],
        ),
      ],
    );
  }

  Widget _score(BuildContext context, HealthScore score) {
    final theme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final icon = switch (score.grade) {
      HealthGrade.good => Icons.check_circle_outline,
      HealthGrade.caution => Icons.info_outline,
      HealthGrade.warning => Icons.warning_amber,
      HealthGrade.noData => Icons.help_outline,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (score.score != null)
          Text(
            l10n.scorePoints(score.score!),
            style: theme.headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        Row(
          children: [
            Icon(icon),
            const SizedBox(width: Spacing.xs),
            Expanded(
              child: Text(
                l10n.gradeLine(score.grade.label(l10n)),
                style: theme.titleMedium,
              ),
            ),
          ],
        ),
        Text(l10n.periodLine(score.from, score.to)),
        if (score.score == null) Text(l10n.noScore),
        for (final factor in score.factors) ...[
          const SizedBox(height: Spacing.sm),
          ..._factor(l10n, factor, theme),
        ],
      ],
    );
  }

  /// 要素の意味と減点の基準は docs/07 §7-2。
  List<Widget> _factor(
    AppLocalizations l10n,
    HealthScoreFactor factor,
    TextTheme theme,
  ) {
    final (title, result, notEvaluated, rule) = switch (factor.type) {
      'WEIGHT_CHANGE' => (
        l10n.factorWeight,
        l10n.factorWeightResult('${factor.value}'),
        l10n.factorWeightSkipped,
        l10n.factorWeightRule,
      ),
      'SYMPTOM_FREQUENCY' => (
        l10n.factorSymptom,
        l10n.factorSymptomResult('${factor.value}'),
        l10n.factorSymptomSkipped,
        l10n.factorSymptomRule,
      ),
      _ => (l10n.factorOther, '', l10n.factorSkipped, ''),
    };
    return [
      Text(title, style: theme.titleSmall),
      if (factor.evaluated) ...[
        Text(result),
        Text(
          factor.penalty == 0 ? l10n.noPenalty : l10n.penalty(factor.penalty),
        ),
      ] else
        Text(notEvaluated),
      Text(rule, style: theme.bodySmall),
    ];
  }

  Widget _vaccinations(BuildContext context, List<NextVaccination> items) {
    void open() => context.push('/pets/$petId/vaccinations');
    final l10n = context.l10n;
    if (items.isEmpty) {
      return Column(
        children: [
          Text(l10n.noVaccinationHistory),
          TextButton(onPressed: open, child: Text(l10n.addVaccinationSchedule)),
        ],
      );
    }
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in items)
          InkWell(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.vaccineName, style: theme.textTheme.titleSmall),
                  Text(
                    item.isScheduled
                        ? l10n.scheduledOn(item.nextDate)
                        : l10n.recommendedOn(item.nextDate),
                  ),
                  Text(
                    item.overdue
                        ? l10n.overdueLine(dueLabel(l10n, item.daysUntil))
                        : dueLabel(l10n, item.daysUntil),
                    style: item.overdue
                        ? TextStyle(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.bold,
                          )
                        : null,
                  ),
                  if (item.lastCompletedDate != null)
                    Text(l10n.lastCompleted(item.lastCompletedDate!)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 読み込み・失敗をセクションごとに表示する。
class _Section<T> extends StatelessWidget {
  const _Section({
    required this.title,
    required this.value,
    required this.onRetry,
    required this.builder,
  });

  final String title;
  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        const SizedBox(height: Spacing.sm),
        value.when(
          // 失敗後の再試行では読み込み中を表示する
          skipLoadingOnRefresh: value.hasValue,
          loading: () => Center(
            child: CircularProgressIndicator(
              semanticsLabel: context.l10n.loadingSection(title),
            ),
          ),
          error: (error, _) => Column(
            children: [
              Text(
                errorMessage(context.l10n, error),
                textAlign: TextAlign.center,
              ),
              TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
            ],
          ),
          data: builder,
        ),
      ],
    ),
  );
}
