import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/session/session.dart';
import '../../core/l10n.dart';

enum VaccinationStatus {
  scheduled('SCHEDULED'),
  completed('COMPLETED'),
  cancelled('CANCELLED');

  const VaccinationStatus(this.value);

  final String value;

  String label(AppLocalizations l10n) => switch (this) {
    scheduled => l10n.statusScheduled,
    completed => l10n.statusCompleted,
    cancelled => l10n.statusCancelled,
  };

  static VaccinationStatus fromValue(String value) =>
      values.firstWhere((s) => s.value == value);
}

class Vaccination {
  const Vaccination({
    required this.id,
    required this.vaccineName,
    required this.scheduledDate,
    required this.status,
    this.completedDate,
  });

  factory Vaccination.fromJson(Map<String, dynamic> json) => Vaccination(
    id: json['vaccinationId'] as int,
    vaccineName: json['vaccineName'] as String,
    scheduledDate: json['scheduledDate'] as String,
    completedDate: json['completedDate'] as String?,
    status: VaccinationStatus.fromValue(json['status'] as String),
  );

  final int id;
  final String vaccineName;

  /// `yyyy-MM-dd`
  final String scheduledDate;
  final String? completedDate;
  final VaccinationStatus status;
}

final vaccinationsProvider = FutureProvider.autoDispose
    .family<List<Vaccination>, int>(
      (ref, petId) => ref
          .watch(apiClientProvider)
          .get(
            '/api/v1/pets/$petId/vaccinations',
            (data) => [
              for (final json in data as List)
                Vaccination.fromJson(json as Map<String, dynamic>),
            ],
          ),
    );

extension VaccinationApi on ApiClient {
  Future<void> createVaccination(
    int petId, {
    required String vaccineName,
    required String scheduledDate,
  }) => post(
    '/api/v1/pets/$petId/vaccinations',
    (_) {},
    body: {'vaccineName': vaccineName, 'scheduledDate': scheduledDate},
  );

  Future<void> completeVaccination(int id, String completedDate) => patch(
    '/api/v1/vaccinations/$id/complete',
    (_) {},
    body: {'completedDate': completedDate},
  );

  Future<void> cancelVaccination(int id) =>
      patch('/api/v1/vaccinations/$id/cancel', (_) {});

  Future<void> rescheduleVaccination(int id, String scheduledDate) => patch(
    '/api/v1/vaccinations/$id/reschedule',
    (_) {},
    body: {'scheduledDate': scheduledDate},
  );

  Future<void> deleteVaccination(int id) => delete('/api/v1/vaccinations/$id');
}
