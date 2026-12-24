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

class AnalysisScreen extends ConsumerWidget {
  const AnalysisScreen({super.key, required this.petId});

  final int petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('分析')),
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
              const Text('記録をもとにした参考値です。医学的な診断ではありません。気になる症状は獣医師に相談してください。'),
              _Section(
                title: '体重の推移',
                value: ref.watch(weightTrendProvider(petId)),
                onRetry: () => ref.invalidate(weightTrendProvider(petId)),
                builder: (trend) => _weight(context, trend),
              ),
              _Section(
                title: '健康スコア',
                value: ref.watch(healthScoreProvider(petId)),
                onRetry: () => ref.invalidate(healthScoreProvider(petId)),
                builder: (score) => _score(context, score),
              ),
              _Section(
                title: 'ワクチン接種予定',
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
    if (trend.points.isEmpty) {
      return Column(
        children: [
          const Text('体重の記録がまだありません。'),
          TextButton(
            onPressed: () => context.push('/pets/$petId/health'),
            child: const Text('健康記録を追加する'),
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
            '最新 ${kg(trend.latest!)}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        if (change != null)
          Text('最初の記録からの変化 ${change > 0 ? '+' : ''}${kg(change)}'),
        Text(rate == null ? '変化率は計算できません' : '変化率 ${signed(rate)}%'),
        const SizedBox(height: Spacing.sm),
        WeightChart(points: trend.points),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text('記録の一覧（${trend.points.length}件）'),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final p in trend.points.reversed)
              Text('${p.date}　${kg(p.weight)}'),
          ],
        ),
      ],
    );
  }

  Widget _score(BuildContext context, HealthScore score) {
    final theme = Theme.of(context).textTheme;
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
          Text('${score.score} / 100点', style: theme.headlineSmall),
        Row(
          children: [
            Icon(icon),
            const SizedBox(width: Spacing.xs),
            Expanded(
              child: Text('評価：${score.grade.label}', style: theme.titleMedium),
            ),
          ],
        ),
        Text('対象期間 ${score.from} 〜 ${score.to}'),
        if (score.score == null) const Text('直近30日の健康記録がないため、スコアを計算できません。'),
        for (final factor in score.factors) ...[
          const SizedBox(height: Spacing.sm),
          ..._factor(factor, theme),
        ],
      ],
    );
  }

  /// 要素の意味と減点の基準は docs/07 §7-2。
  List<Widget> _factor(HealthScoreFactor factor, TextTheme theme) {
    final (title, result, notEvaluated, rule) = switch (factor.type) {
      'WEIGHT_CHANGE' => (
        '体重の変化',
        '期間内の最初と最後の体重の差は ${factor.value}% です。',
        '期間内の体重の記録が2日分未満などのため、評価していません。',
        '5%以上の増減で15点、10%以上で30点を引きます。',
      ),
      'SYMPTOM_FREQUENCY' => (
        '症状の頻度',
        '症状を記録した日は ${factor.value}日です。',
        '期間内の健康記録がないため、評価していません。',
        '1日につき10点（最大40点）を引きます。',
      ),
      _ => ('その他の項目', '', '評価していません。', ''),
    };
    return [
      Text(title, style: theme.titleSmall),
      if (factor.evaluated) ...[
        Text(result),
        Text(factor.penalty == 0 ? '減点なし' : '減点 ${factor.penalty}点'),
      ] else
        Text(notEvaluated),
      Text(rule, style: theme.bodySmall),
    ];
  }

  Widget _vaccinations(BuildContext context, List<NextVaccination> items) {
    void open() => context.push('/pets/$petId/vaccinations');
    if (items.isEmpty) {
      return Column(
        children: [
          const Text('ワクチン接種予定や接種の履歴がまだありません。'),
          TextButton(onPressed: open, child: const Text('ワクチン接種予定を登録する')),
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
                        ? '予定（登録済み） ${item.nextDate}'
                        : '推奨（前回の接種の1年後） ${item.nextDate}',
                  ),
                  Text(
                    item.overdue
                        ? '期限超過：${dueLabel(item.daysUntil)}'
                        : dueLabel(item.daysUntil),
                    style: item.overdue
                        ? TextStyle(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.bold,
                          )
                        : null,
                  ),
                  if (item.lastCompletedDate != null)
                    Text('前回の接種日 ${item.lastCompletedDate}'),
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
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: Spacing.sm),
        value.when(
          // 失敗後の再試行では読み込み中を表示する
          skipLoadingOnRefresh: value.hasValue,
          loading: () => Center(
            child: CircularProgressIndicator(semanticsLabel: '$titleを読み込み中'),
          ),
          error: (error, _) => Column(
            children: [
              Text(errorMessage(error), textAlign: TextAlign.center),
              TextButton(onPressed: onRetry, child: const Text('再試行')),
            ],
          ),
          data: builder,
        ),
      ],
    ),
  );
}
