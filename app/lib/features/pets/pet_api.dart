import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/session/session.dart';
import '../../core/l10n.dart';

enum PetType {
  dog('DOG'),
  cat('CAT'),
  rabbit('RABBIT'),
  hamster('HAMSTER'),
  bird('BIRD'),
  other('OTHER');

  const PetType(this.value);

  final String value;

  String label(AppLocalizations l10n) => switch (this) {
    dog => l10n.typeDog,
    cat => l10n.typeCat,
    rabbit => l10n.typeRabbit,
    hamster => l10n.typeHamster,
    bird => l10n.typeBird,
    other => l10n.typeOther,
  };

  static PetType fromValue(String? value) =>
      values.firstWhere((t) => t.value == value, orElse: () => other);
}

enum PetGender {
  male('MALE'),
  female('FEMALE');

  const PetGender(this.value);

  final String value;

  String label(AppLocalizations l10n) => switch (this) {
    male => l10n.male,
    female => l10n.female,
  };

  static PetGender? fromValue(String? value) =>
      values.where((g) => g.value == value).firstOrNull;
}

/// 一覧の1件。
class PetSummary {
  const PetSummary({
    required this.id,
    required this.name,
    required this.type,
    this.weight,
    this.breed,
  });

  factory PetSummary.fromJson(Map<String, dynamic> json) => PetSummary(
    id: json['id'] as int,
    name: json['name'] as String,
    type: PetType.fromValue(json['petType'] as String?),
    weight: (json['weight'] as num?)?.toDouble(),
    breed: json['breed'] as String?,
  );

  final int id;
  final String name;
  final PetType type;
  final double? weight;
  final String? breed;
}

/// 詳細。登録・更新の送信内容にも使う（更新は全項目の置き換え、docs/07 §5-4）。
class Pet {
  const Pet({
    this.id = 0,
    required this.name,
    required this.type,
    this.birthDate,
    this.gender,
    this.weight,
    this.breed,
    this.neutered = false,
    this.microchipNumber,
    this.rawType,
    this.rawGender,
  });

  factory Pet.fromJson(Map<String, dynamic> json) => Pet(
    id: json['id'] as int,
    name: json['name'] as String,
    type: PetType.fromValue(json['petType'] as String?),
    birthDate: json['birthDate'] as String?,
    gender: PetGender.fromValue(json['gender'] as String?),
    weight: (json['weight'] as num?)?.toDouble(),
    breed: json['breed'] as String?,
    neutered: json['neutered'] as bool? ?? false,
    microchipNumber: json['microchipNumber'] as String?,
    rawType: _unknown(json['petType'], PetType.values.map((t) => t.value)),
    rawGender: _unknown(json['gender'], PetGender.values.map((g) => g.value)),
  );

  static String? _unknown(Object? value, Iterable<String> known) =>
      known.contains(value) ? null : value as String?;

  final int id;
  final String name;
  final PetType type;

  /// `yyyy-MM-dd`
  final String? birthDate;
  final PetGender? gender;
  final double? weight;
  final String? breed;
  final bool neutered;
  final String? microchipNumber;

  /// このアプリが知らないサーバーの値。編集で変えないように、そのまま送り返す。
  final String? rawType;
  final String? rawGender;

  Map<String, dynamic> toJson() => {
    'name': name,
    'petType': rawType ?? type.value,
    'birthDate': birthDate,
    'gender': rawGender ?? gender?.value,
    'weight': weight,
    'breed': breed,
    'neutered': neutered,
    'microchipNumber': microchipNumber,
  };
}

final petsProvider = FutureProvider.autoDispose<List<PetSummary>>(
  (ref) => ref
      .watch(apiClientProvider)
      .get(
        '/api/v1/pets',
        (data) => [
          for (final json in data as List)
            PetSummary.fromJson(json as Map<String, dynamic>),
        ],
      ),
);

final petProvider = FutureProvider.autoDispose.family<Pet, int>(
  (ref, petId) => ref
      .watch(apiClientProvider)
      .get(
        '/api/v1/pets/$petId',
        (data) => Pet.fromJson(data as Map<String, dynamic>),
      ),
);

extension PetApi on ApiClient {
  Future<int> createPet(Pet pet) => post(
    '/api/v1/pets',
    (data) => (data as Map)['petId'] as int,
    body: pet.toJson(),
  );

  Future<void> updatePet(int petId, Pet pet) =>
      patch('/api/v1/pets/$petId', (_) {}, body: pet.toJson());

  Future<void> deletePet(int petId) => delete('/api/v1/pets/$petId');
}
