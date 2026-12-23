import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/date/due_label.dart';
import '../../core/date/jst.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/snack.dart';
import '../analysis/analysis_api.dart';
import '../health/record_form_page.dart';
import 'vaccination_api.dart';

/// ワクチン予定の変更後に取り直すもの。
/// 画面を離れた後に書き込みが終わっても反映できるように、[ProviderContainer] で行う。
void _invalidate(ProviderContainer container, int petId) {
  container.invalidate(vaccinationsProvider(petId));
  container.invalidate(nextVaccinationsProvider(petId));
}

class VaccinationScreen extends ConsumerStatefulWidget {
  const VaccinationScreen({super.key, required this.petId});

  final int petId;

  @override
  ConsumerState<VaccinationScreen> createState() => _VaccinationScreenState();
}

class _VaccinationScreenState extends ConsumerState<VaccinationScreen> {
  bool _busy = false;

  void _openForm() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _VaccinationForm(petId: widget.petId),
    ),
  );

  Future<void> _run(
    Future<void> Function(ApiClient api) action,
    String done,
  ) async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await action(ref.read(apiClientProvider));
      if (mounted) showSnack(context, done);
    } catch (e) {
      // 別の端末で状態が変わった場合（VACCINATION-003 など）も下で取り直す
      if (mounted) showSnack(context, errorMessage(e));
    }
    _invalidate(container, widget.petId);
    if (!mounted) return;
    try {
      // 一覧が新しくなるまで操作させない
      await ref.read(vaccinationsProvider(widget.petId).future);
    } catch (_) {
      // 一覧のエラー表示に任せる
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _complete(Vaccination v) async {
    final today = todayJst();
    final date = await pickDate(
      context,
      initial: today,
      last: today,
      helpText: '接種日を選択',
      confirmText: '接種完了',
    );
    if (date == null) return;
    await _run(
      (api) => api.completeVaccination(v.id, formatDate(date)),
      '接種完了を登録しました。',
    );
  }

  Future<void> _reschedule(Vaccination v) async {
    final date = await pickDate(
      context,
      initial: todayJst(),
      helpText: '新しい接種予定日を選択',
      confirmText: '再登録',
    );
    if (date == null) return;
    await _run(
      (api) => api.rescheduleVaccination(v.id, formatDate(date)),
      '予定を再登録しました。',
    );
  }

  Future<void> _cancel(Vaccination v) async {
    if (!await showConfirmDialog(
      context,
      title: '予定を中止しますか？',
      message: '「${v.vaccineName}」の予定を中止します。',
      okLabel: '中止する',
    )) {
      return;
    }
    await _run((api) => api.cancelVaccination(v.id), '予定を中止しました。');
  }

  Future<void> _delete(Vaccination v) async {
    if (!await showConfirmDialog(
      context,
      title: '予定を削除しますか？',
      message: '「${v.vaccineName}」を削除します。',
      okLabel: '削除する',
    )) {
      return;
    }
    await _run((api) => api.deleteVaccination(v.id), '予定を削除しました。');
  }

  @override
  Widget build(BuildContext context) {
    final provider = vaccinationsProvider(widget.petId);
    // 処理中は戻れない
    return PopScope(
      canPop: !_busy,
      child: _scaffold(ref.watch(provider), () => ref.refresh(provider.future)),
    );
  }

  Widget _scaffold(
    AsyncValue<List<Vaccination>> value,
    Future<Object?> Function() onRefresh,
  ) {
    return Scaffold(
      appBar: AppBar(title: const Text('ワクチン接種予定')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('予定を追加'),
      ),
      body: SafeArea(
        child: AsyncStateView(
          value: value,
          onRefresh: onRefresh,
          isEmpty: (items) => items.isEmpty,
          emptyMessage: 'ワクチン接種予定はまだありません。\n「予定を追加」から登録できます。',
          builder: _list,
        ),
      ),
    );
  }

  Widget _list(List<Vaccination> items) {
    List<Vaccination> of(VaccinationStatus status) => [
      for (final v in items)
        if (v.status == status) v,
    ];
    // 予定は近い順、完了と中止は新しい順
    final sections = {
      VaccinationStatus.scheduled: of(VaccinationStatus.scheduled)
        ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate)),
      VaccinationStatus.completed: of(VaccinationStatus.completed)
        ..sort(
          (a, b) => (b.completedDate ?? '').compareTo(a.completedDate ?? ''),
        ),
      VaccinationStatus.cancelled: of(VaccinationStatus.cancelled)
        ..sort((a, b) => b.scheduledDate.compareTo(a.scheduledDate)),
    };
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      // 下の余白は追加ボタンに隠れないため
      padding: const EdgeInsets.fromLTRB(
        Spacing.md,
        Spacing.xs,
        Spacing.md,
        96,
      ),
      children: [
        const Text('接種予定日が7日以内になると、朝9時に一度だけ通知でお知らせします。'),
        for (final MapEntry(key: status, value: list) in sections.entries)
          if (list.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: Spacing.md),
              child: Semantics(
                header: true,
                child: Text(
                  status.label,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            for (final v in list) _tile(v),
          ],
      ],
    );
  }

  Widget _tile(Vaccination v) {
    final theme = Theme.of(context);
    final days = v.status == VaccinationStatus.scheduled
        ? daysUntil(v.scheduledDate)
        : null;
    return AppCard(
      key: ValueKey(v.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(v.vaccineName, style: theme.textTheme.titleMedium),
          Text(
            v.status == VaccinationStatus.completed
                ? '接種日 ${v.completedDate ?? '—'}'
                : '予定日 ${v.scheduledDate}',
          ),
          if (days != null)
            Text(
              dueLabel(days),
              style: TextStyle(
                color: days < 0 ? theme.colorScheme.error : null,
                fontWeight: FontWeight.bold,
              ),
            ),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: Spacing.xs,
            children: [
              if (v.status == VaccinationStatus.scheduled) ...[
                TextButton(
                  onPressed: _busy ? null : () => _complete(v),
                  child: Text('接種完了', semanticsLabel: '${v.vaccineName}の接種完了'),
                ),
                TextButton(
                  onPressed: _busy ? null : () => _cancel(v),
                  child: Text('中止', semanticsLabel: '${v.vaccineName}を中止'),
                ),
              ],
              if (v.status == VaccinationStatus.cancelled)
                TextButton(
                  onPressed: _busy ? null : () => _reschedule(v),
                  child: Text('再登録', semanticsLabel: '${v.vaccineName}を再登録'),
                ),
              TextButton(
                onPressed: _busy ? null : () => _delete(v),
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                child: Text('削除', semanticsLabel: '${v.vaccineName}を削除'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VaccinationForm extends ConsumerStatefulWidget {
  const _VaccinationForm({required this.petId});

  final int petId;

  @override
  ConsumerState<_VaccinationForm> createState() => _VaccinationFormState();
}

class _VaccinationFormState extends ConsumerState<_VaccinationForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _initialDate = todayJst();
  late DateTime _date = _initialDate;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await pickDate(context, initial: _date);
    if (picked == null || !mounted) return;
    setState(() => _date = parseDate(formatDate(picked)));
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await ref
          .read(apiClientProvider)
          .createVaccination(
            widget.petId,
            vaccineName: _name.text.trim(),
            scheduledDate: formatDate(_date),
          );
      _invalidate(container, widget.petId);
      if (!mounted) return;
      showSnack(context, '予定を登録しました。');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) => RecordFormPage(
    title: 'ワクチン接種予定を追加',
    formKey: _formKey,
    dirty: _name.text.isNotEmpty || _date != _initialDate,
    busy: _busy,
    error: _error,
    submitLabel: '登録',
    onSubmit: _save,
    onChanged: () => setState(() {}),
    children: [
      TextFormField(
        controller: _name,
        validator: (v) {
          final name = (v ?? '').trim();
          if (name.isEmpty) return 'ワクチン名を入力してください。';
          return name.length > 100 ? 'ワクチン名は100文字以内で入力してください。' : null;
        },
        decoration: const InputDecoration(
          labelText: 'ワクチン名',
          hintText: '例: 混合ワクチン、狂犬病',
        ),
      ),
      const SizedBox(height: Spacing.sm),
      DateTile(label: '接種予定日', date: _date, onTap: _busy ? null : _pickDate),
    ],
  );
}
