import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/session/session.dart';
import '../../core/l10n.dart';

class WeightPoint {
  const WeightPoint(this.date, this.weight);

  /// `yyyy-MM-dd`
  final String date;
  final double weight;
}

class WeightTrend {
  const WeightTrend({
    required this.points,
    this.latest,
    this.change,
    this.changeRate,
  });

  factory WeightTrend.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] as Map<String, dynamic>?;
    return WeightTrend(
      points: [
        for (final p in json['points'] as List)
          WeightPoint(
            (p as Map)['date'] as String,
            (p['weight'] as num).toDouble(),
          ),
      ],
      latest: (summary?['latest'] as num?)?.toDouble(),
      change: (summary?['change'] as num?)?.toDouble(),
      changeRate: (summary?['changeRate'] as num?)?.toDouble(),
    );
  }

  final List<WeightPoint> points;
  final double? latest;
  final double? change;

  /// 変化率（%）。
  final double? changeRate;
}

enum HealthGrade {
  good('GOOD'),
  caution('CAUTION'),
  warning('WARNING'),
  noData('NO_DATA');

  const HealthGrade(this.value);

  final String value;

  String label(AppLocalizations l10n) => switch (this) {
    good => l10n.gradeGood,
    caution => l10n.gradeCaution,
    warning => l10n.gradeWarning,
    noData => l10n.gradeNoData,
  };

  static HealthGrade fromValue(String? value) =>
      values.firstWhere((g) => g.value == value, orElse: () => noData);
}

class HealthScoreFactor {
  const HealthScoreFactor({
    required this.type,
    required this.evaluated,
    required this.penalty,
    this.value,
  });

  /// `WEIGHT_CHANGE` / `SYMPTOM_FREQUENCY`
  final String type;
  final bool evaluated;
  final int penalty;
  final num? value;
}

class HealthScore {
  const HealthScore({
    required this.grade,
    required this.from,
    required this.to,
    required this.factors,
    this.score,
  });

  factory HealthScore.fromJson(Map<String, dynamic> json) {
    final period = json['period'] as Map;
    return HealthScore(
      score: json['score'] as int?,
      grade: HealthGrade.fromValue(json['grade'] as String?),
      from: period['from'] as String,
      to: period['to'] as String,
      factors: [
        for (final f in json['factors'] as List)
          HealthScoreFactor(
            type: (f as Map)['type'] as String,
            evaluated: f['evaluated'] as bool,
            penalty: f['penalty'] as int,
            value: f['value'] as num?,
          ),
      ],
    );
  }

  final int? score;
  final HealthGrade grade;
  final String from;
  final String to;
  final List<HealthScoreFactor> factors;
}

class NextVaccination {
  const NextVaccination({
    required this.vaccineName,
    required this.nextDate,
    required this.isScheduled,
    required this.overdue,
    required this.daysUntil,
    this.lastCompletedDate,
  });

  factory NextVaccination.fromJson(Map<String, dynamic> json) =>
      NextVaccination(
        vaccineName: json['vaccineName'] as String,
        nextDate: json['nextDate'] as String,
        lastCompletedDate: json['lastCompletedDate'] as String?,
        isScheduled: json['source'] == 'SCHEDULED',
        overdue: json['overdue'] as bool,
        daysUntil: json['daysUntil'] as int,
      );

  final String vaccineName;

  /// `yyyy-MM-dd`
  final String nextDate;
  final String? lastCompletedDate;

  /// 登録済みの予定なら true、前回接種日からの推奨日なら false。
  final bool isScheduled;
  final bool overdue;
  final int daysUntil;
}

final weightTrendProvider = FutureProvider.autoDispose.family<WeightTrend, int>(
  (ref, petId) => ref
      .watch(apiClientProvider)
      .get(
        '/api/v1/analysis/pets/$petId/weight',
        (data) => WeightTrend.fromJson(data as Map<String, dynamic>),
      ),
);

final healthScoreProvider = FutureProvider.autoDispose.family<HealthScore, int>(
  (ref, petId) => ref
      .watch(apiClientProvider)
      .get(
        '/api/v1/analysis/pets/$petId/health-score',
        (data) => HealthScore.fromJson(data as Map<String, dynamic>),
      ),
);

final nextVaccinationsProvider = FutureProvider.autoDispose
    .family<List<NextVaccination>, int>(
      (ref, petId) => ref
          .watch(apiClientProvider)
          .get(
            '/api/v1/analysis/pets/$petId/vaccination/next',
            (data) => [
              for (final json in (data as Map)['items'] as List)
                NextVaccination.fromJson(json as Map<String, dynamic>),
            ],
          ),
    );
