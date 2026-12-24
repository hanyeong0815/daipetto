import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/session/session.dart';
import '../analysis/analysis_api.dart';

class HealthRecord {
  const HealthRecord({
    required this.id,
    required this.recordedDate,
    this.weight,
    this.symptom,
    this.memo,
  });

  factory HealthRecord.fromJson(Map<String, dynamic> json) => HealthRecord(
    id: json['healthRecordId'] as int,
    recordedDate: json['recordedDate'] as String,
    weight: (json['weight'] as num?)?.toDouble(),
    symptom: json['symptom'] as String?,
    memo: json['memo'] as String?,
  );

  final int id;

  /// `yyyy-MM-dd`
  final String recordedDate;
  final double? weight;
  final String? symptom;
  final String? memo;
}

/// 推移の線に使う直近8件の体重（古い順）。[records] は新しい順。
List<WeightPoint> weightHistory(List<HealthRecord> records) => [
  for (final r
      in records.where((r) => r.weight != null).take(8).toList().reversed)
    WeightPoint(r.recordedDate, r.weight!),
];

/// 新しい順（記録日、同じ日は後から登録した順）。
final healthRecordsProvider = FutureProvider.autoDispose
    .family<List<HealthRecord>, int>(
      (ref, petId) => ref
          .watch(apiClientProvider)
          .get(
            '/api/v1/pets/$petId/health-records',
            (data) =>
                [
                  for (final json in data as List)
                    HealthRecord.fromJson(json as Map<String, dynamic>),
                ]..sort((a, b) {
                  final byDate = b.recordedDate.compareTo(a.recordedDate);
                  return byDate != 0 ? byDate : b.id.compareTo(a.id);
                }),
          ),
    );

extension HealthRecordApi on ApiClient {
  Future<void> createHealthRecord(int petId, Map<String, dynamic> body) =>
      post('/api/v1/pets/$petId/health-records', (_) {}, body: body);

  /// 送らない（または null の）項目は変わらない。症状とメモは空文字で消去する（docs/07 §6-3）。
  Future<void> updateHealthRecord(int id, Map<String, dynamic> body) =>
      patch('/api/v1/health-records/$id', (_) {}, body: body);

  Future<void> deleteHealthRecord(int id) =>
      delete('/api/v1/health-records/$id');
}
