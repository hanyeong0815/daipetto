import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/date/due_label.dart';
import '../../core/date/jst.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/snack.dart';
import '../notifications/notification_api.dart';
import '../vaccinations/vaccination_api.dart';
import 'pet_api.dart';
import 'pet_format.dart';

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
      title: '${pet.name}を削除しますか？',
      message: '削除したペットは元に戻せません。',
      okLabel: '削除する',
    );
    if (!confirmed || !mounted || _deleting) return;
    setState(() => _deleting = true);
    try {
      await ref.read(apiClientProvider).deletePet(widget.petId);
      if (mounted) _backToList('ペットを削除しました。');
    } catch (e) {
      if (!mounted) return;
      final error = ApiException.from(e);
      if (error.status == 404 || error.status == 409) {
        _backToList(error.message);
      } else {
        setState(() => _deleting = false);
        showSnack(context, error.message);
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
          title: Text(pet?.name ?? 'ペット詳細'),
          actions: [
            if (pet != null)
              IconButton(
                tooltip: 'ペット情報を編集',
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
    final birthDate = pet.birthDate;
    final age = birthDate == null ? null : ageLabel(birthDate);
    final weight = pet.weight;
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (label, value) in [
                  ('名前', pet.name),
                  ('種類', pet.type.label),
                  ('品種', pet.breed),
                  ('生年月日', birthDate),
                  ('年齢', age),
                  (
                    '性別',
                    pet.gender?.label ?? (pet.rawGender == null ? null : '未設定'),
                  ),
                  ('体重', weight == null ? null : '${formatWeight(weight)} kg'),
                  ('不妊手術', pet.neutered ? '済み' : '未実施'),
                  ('マイクロチップ番号', pet.microchipNumber),
                ])
                  _Field(label, value ?? '未登録'),
              ],
            ),
          ),
          for (final (icon, label, path) in const [
            (Icons.monitor_heart_outlined, '健康記録', 'health'),
            (Icons.show_chart, '分析', 'analysis'),
          ])
            AppCard(
              onTap: () => context.push('/pets/${widget.petId}/$path'),
              child: Row(
                children: [
                  Icon(icon),
                  const SizedBox(width: Spacing.sm),
                  Expanded(child: Text(label)),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          _UpcomingVaccinations(widget.petId),
          const SizedBox(height: Spacing.md),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(48, 48),
            ),
            onPressed: _deleting ? null : () => _delete(pet),
            icon: const Icon(Icons.delete_outline),
            label: Text(_deleting ? '削除中…' : 'このペットを削除'),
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
        padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: text.labelMedium),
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
    final children = ref
        .watch(vaccinationsProvider(petId))
        .when<List<Widget>>(
          loading: () => const [Text('読み込み中…')],
          error: (_, _) => [
            const Text('ワクチン接種予定を取得できませんでした。'),
            TextButton(
              onPressed: () => ref.invalidate(vaccinationsProvider(petId)),
              child: const Text('再試行'),
            ),
          ],
          data: (all) {
            final upcoming = all
                .where((v) => v.status == VaccinationStatus.scheduled)
                .take(3);
            return [
              if (upcoming.isEmpty) const Text('予定はありません。'),
              for (final v in upcoming)
                Text(
                  '${v.vaccineName}: ${v.scheduledDate}'
                  '（${dueLabel(daysUntil(v.scheduledDate))}）',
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
                  'ワクチン接種予定',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}
