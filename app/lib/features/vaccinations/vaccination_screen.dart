import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/date/due_label.dart';
import '../../core/date/jst.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/date_stamp.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/figure.dart';
import '../../core/widgets/snack.dart';
import '../analysis/analysis_api.dart';
import '../health/record_form_page.dart';
import '../notifications/notification_api.dart';
import 'vaccination_api.dart';
import '../../core/l10n.dart';

/// ワクチン予定の変更後に取り直すもの。
/// 画面を離れた後に書き込みが終わっても反映できるように、[ProviderContainer] で行う。
void _invalidate(ProviderContainer container, int petId) {
  container.invalidate(vaccinationsProvider(petId));
  container.invalidate(nextVaccinationsProvider(petId));
  // 予定を削除すると、その予定の通知もサーバーから消える
  container.invalidate(notificationsProvider);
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
      if (mounted) showSnack(context, errorMessage(context.l10n, e));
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
      helpText: context.l10n.completedPickerHelp,
      confirmText: context.l10n.completeVaccination,
    );
    if (date == null || !mounted) return;
    await _run(
      (api) => api.completeVaccination(v.id, formatDate(date)),
      context.l10n.completedDone,
    );
  }

  Future<void> _reschedule(Vaccination v) async {
    final date = await pickDate(
      context,
      initial: todayJst(),
      helpText: context.l10n.reschedulePickerHelp,
      confirmText: context.l10n.reschedule,
    );
    if (date == null || !mounted) return;
    await _run(
      (api) => api.rescheduleVaccination(v.id, formatDate(date)),
      context.l10n.rescheduled,
    );
  }

  Future<void> _cancel(Vaccination v) async {
    if (!await showConfirmDialog(
      context,
      title: context.l10n.cancelScheduleTitle,
      message: context.l10n.cancelScheduleMessage(v.vaccineName),
      okLabel: context.l10n.cancelScheduleOk,
    )) {
      return;
    }
    if (!mounted) return;
    await _run(
      (api) => api.cancelVaccination(v.id),
      context.l10n.scheduleCancelled,
    );
  }

  Future<void> _delete(Vaccination v) async {
    if (!await showConfirmDialog(
      context,
      title: context.l10n.deleteScheduleTitle,
      message: context.l10n.deleteScheduleMessage(v.vaccineName),
      okLabel: context.l10n.deleteConfirmOk,
    )) {
      return;
    }
    if (!mounted) return;
    await _run(
      (api) => api.deleteVaccination(v.id),
      context.l10n.scheduleDeleted,
    );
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
      appBar: AppBar(title: Text(context.l10n.vaccinationSchedule)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: Text(context.l10n.addSchedule),
      ),
      body: SafeArea(
        child: AsyncStateView(
          value: value,
          onRefresh: onRefresh,
          isEmpty: (items) => items.isEmpty,
          emptyMessage: context.l10n.noSchedules,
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
        Text(
          context.l10n.reminderInfo,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        for (final MapEntry(key: status, value: list) in sections.entries)
          if (list.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(
                top: Spacing.lg,
                bottom: Spacing.xs,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  status.label(context.l10n),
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
    final l10n = context.l10n;
    final days = v.status == VaccinationStatus.scheduled
        ? daysUntil(v.scheduledDate)
        : null;
    final scheduled = v.status == VaccinationStatus.scheduled;
    return AppCard(
      key: ValueKey(v.id),
      // 右上の「⋮」の分、上と右の余白を詰める
      padding: const EdgeInsets.fromLTRB(Spacing.md, 4, 4, Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Beside(
                    leading: DateStamp(
                      v.status == VaccinationStatus.completed
                          ? v.completedDate ?? v.scheduledDate
                          : v.scheduledDate,
                      overdue: days != null && days < 0,
                      neutral: !scheduled,
                    ),
                    top: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v.vaccineName, style: theme.textTheme.titleMedium),
                        Text(
                          v.status == VaccinationStatus.completed
                              ? l10n.completedOn(v.completedDate ?? '—')
                              : l10n.plannedDate(v.scheduledDate),
                        ),
                        if (days != null) ...[
                          const SizedBox(height: 4),
                          Pill(dueLabel(l10n, days), alert: days < 0),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              RowMenu(
                tooltip: l10n.itemActions(v.vaccineName),
                enabled: !_busy,
                items: [
                  if (scheduled)
                    (
                      label: l10n.cancelAction,
                      semantics: l10n.cancelSemantics(v.vaccineName),
                      run: () => _cancel(v),
                      danger: false,
                    ),
                  (
                    label: l10n.delete,
                    semantics: l10n.deleteSemantics(v.vaccineName),
                    run: () => _delete(v),
                    danger: true,
                  ),
                ],
              ),
            ],
          ),
          if (v.status != VaccinationStatus.completed)
            Padding(
              padding: const EdgeInsets.only(top: 12, right: 12),
              child: FilledButton.tonal(
                onPressed: _busy
                    ? null
                    : () => scheduled ? _complete(v) : _reschedule(v),
                child: Text(
                  scheduled ? l10n.completeVaccination : l10n.reschedule,
                  semanticsLabel: scheduled
                      ? l10n.completeSemantics(v.vaccineName)
                      : l10n.rescheduleSemantics(v.vaccineName),
                ),
              ),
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
  Object? _error;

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
      showSnack(context, context.l10n.scheduleRegistered);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) => RecordFormPage(
    title: context.l10n.addScheduleTitle,
    formKey: _formKey,
    dirty: _name.text.isNotEmpty || _date != _initialDate,
    busy: _busy,
    error: switch (_error) {
      null => null,
      final e => errorMessage(context.l10n, e),
    },
    submitLabel: context.l10n.registerAction,
    onSubmit: _save,
    onChanged: () => setState(() {}),
    children: [
      TextFormField(
        controller: _name,
        validator: (v) {
          final name = (v ?? '').trim();
          if (name.isEmpty) return context.l10n.vaccineNameRequired;
          return name.length > 100 ? context.l10n.vaccineNameTooLong : null;
        },
        decoration: InputDecoration(
          labelText: context.l10n.vaccineName,
          hintText: context.l10n.vaccineNameHint,
        ),
      ),
      const SizedBox(height: Spacing.md),
      DateField(
        label: context.l10n.scheduleDate,
        value: formatDate(_date),
        onTap: _busy ? null : _pickDate,
      ),
    ],
  );
}
