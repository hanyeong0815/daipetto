import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/date/jst.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/figure.dart';
import '../../core/widgets/snack.dart';
import '../analysis/analysis_api.dart';
import '../pets/pet_format.dart';
import 'health_record_api.dart';
import 'record_form_page.dart';
import '../../core/l10n.dart';

/// 健康記録の変更後に取り直すもの。
/// 画面を離れた後に書き込みが終わっても反映できるように、[ProviderContainer] で行う。
void _invalidate(ProviderContainer container, int petId) {
  container.invalidate(healthRecordsProvider(petId));
  container.invalidate(weightTrendProvider(petId));
  container.invalidate(healthScoreProvider(petId));
}

class HealthRecordScreen extends ConsumerStatefulWidget {
  const HealthRecordScreen({super.key, required this.petId});

  final int petId;

  @override
  ConsumerState<HealthRecordScreen> createState() => _HealthRecordScreenState();
}

class _HealthRecordScreenState extends ConsumerState<HealthRecordScreen> {
  bool _busy = false;

  void _openForm([HealthRecord? record]) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _HealthRecordForm(petId: widget.petId, record: record),
    ),
  );

  Future<void> _delete(HealthRecord record) async {
    final confirmed = await showConfirmDialog(
      context,
      title: context.l10n.deleteRecordTitle,
      message: context.l10n.deleteRecordMessage(record.recordedDate),
      okLabel: context.l10n.deleteConfirmOk,
    );
    if (!confirmed || !mounted || _busy) return;
    setState(() => _busy = true);
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await ref.read(apiClientProvider).deleteHealthRecord(record.id);
      if (mounted) showSnack(context, context.l10n.recordDeleted);
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(context.l10n, e));
    }
    _invalidate(container, widget.petId);
    if (!mounted) return;
    try {
      // 一覧が新しくなるまで操作させない
      await ref.read(healthRecordsProvider(widget.petId).future);
    } catch (_) {
      // 一覧のエラー表示に任せる
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = healthRecordsProvider(widget.petId);
    // 処理中は戻れない
    return PopScope(
      canPop: !_busy,
      child: _scaffold(ref.watch(provider), () => ref.refresh(provider.future)),
    );
  }

  Widget _scaffold(
    AsyncValue<List<HealthRecord>> value,
    Future<Object?> Function() onRefresh,
  ) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.healthRecords)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: Text(context.l10n.addRecord),
      ),
      body: SafeArea(
        child: AsyncStateView(
          value: value,
          onRefresh: onRefresh,
          isEmpty: (records) => records.isEmpty,
          emptyMessage: context.l10n.noHealthRecords,
          builder: (records) => ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            // 下の余白は追加ボタンに隠れないため
            padding: const EdgeInsets.fromLTRB(
              Spacing.md,
              Spacing.xs,
              Spacing.md,
              96,
            ),
            itemCount: records.length,
            itemBuilder: (context, i) => _tile(records[i]),
          ),
        ),
      ),
    );
  }

  Widget _tile(HealthRecord record) {
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return AppCard(
      key: ValueKey(record.id),
      // 右上の「⋮」が高さを持つので、上と右の余白を詰めて、見た目を16にそろえる
      padding: const EdgeInsets.fromLTRB(Spacing.md, 4, 4, Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.recordedDate,
                  style: text.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              RowMenu(
                tooltip: l10n.recordActions(record.recordedDate),
                enabled: !_busy,
                items: [
                  (
                    label: l10n.edit,
                    semantics: l10n.editRecordOn(record.recordedDate),
                    run: () => _openForm(record),
                    danger: false,
                  ),
                  (
                    label: l10n.delete,
                    semantics: l10n.deleteRecordOn(record.recordedDate),
                    run: () => _delete(record),
                    danger: true,
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (record.weight != null)
                  Figure(
                    displayWeight(record.weight!),
                    kgUnit,
                    semanticsLabel: l10n.weightColon(
                      weightText(record.weight!),
                    ),
                  ),
                if (record.symptom?.isNotEmpty ?? false) ...[
                  const SizedBox(height: Spacing.xs),
                  Pill(l10n.symptomColon(record.symptom!), neutral: true),
                ],
                if (record.memo?.isNotEmpty ?? false) ...[
                  const SizedBox(height: Spacing.xs),
                  Text(l10n.memoColon(record.memo!)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthRecordForm extends ConsumerStatefulWidget {
  const _HealthRecordForm({required this.petId, this.record});

  final int petId;

  /// null なら新規登録。
  final HealthRecord? record;

  @override
  ConsumerState<_HealthRecordForm> createState() => _HealthRecordFormState();
}

class _HealthRecordFormState extends ConsumerState<_HealthRecordForm> {
  final _formKey = GlobalKey<FormState>();
  late final DateTime _initialDate = widget.record == null
      ? todayJst()
      : parseDate(widget.record!.recordedDate);
  late DateTime _date = _initialDate;
  late final _weight = TextEditingController(
    text: switch (widget.record?.weight) {
      final weight? => formatWeight(weight),
      null => '',
    },
  );
  late final _symptom = TextEditingController(text: widget.record?.symptom);
  late final _memo = TextEditingController(text: widget.record?.memo);
  late final List<String> _initialTexts;
  bool _busy = false;
  LocalizedText? _error;

  List<String> get _texts => [_weight.text, _symptom.text, _memo.text];

  bool get _dirty =>
      _date != _initialDate ||
      Iterable<int>.generate(3).any((i) => _texts[i] != _initialTexts[i]);

  @override
  void initState() {
    super.initState();
    _initialTexts = _texts;
  }

  @override
  void dispose() {
    _weight.dispose();
    _symptom.dispose();
    _memo.dispose();
    super.dispose();
  }

  String? _validateWeight(String? value) {
    final input = (value ?? '').trim();
    if (input.isEmpty) {
      return widget.record?.weight == null ? null : context.l10n.weightKeep;
    }
    return parseWeight(input) != null ? null : context.l10n.weightRange;
  }

  Future<void> _pickDate() async {
    final today = todayJst();
    final picked = await pickDate(context, initial: _date, last: today);
    if (picked == null || !mounted) return;
    setState(() => _date = parseDate(formatDate(picked)));
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final weight = parseWeight(_weight.text);
    final symptom = _symptom.text.trim();
    final memo = _memo.text.trim();
    final record = widget.record;
    if (weight == null &&
        symptom.isEmpty &&
        memo.isEmpty &&
        record?.weight == null) {
      setState(() => _error = (l10n) => l10n.recordNeedsValue);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    // 編集では空文字を送ると症状・メモが消去される（docs/07 §6-3）
    final body = {
      'recordedDate': formatDate(_date),
      'weight': ?weight,
      if (record != null || symptom.isNotEmpty) 'symptom': symptom,
      if (record != null || memo.isNotEmpty) 'memo': memo,
    };
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      final api = ref.read(apiClientProvider);
      if (record == null) {
        await api.createHealthRecord(widget.petId, body);
      } else {
        await api.updateHealthRecord(record.id, body);
      }
      _invalidate(container, widget.petId);
      if (!mounted) return;
      showSnack(context, context.l10n.recordSaved);
      Navigator.pop(context);
    } catch (e) {
      final error = ApiException.from(e);
      if (error.status == 404) _invalidate(container, widget.petId);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => RecordFormPage(
    title: widget.record == null
        ? context.l10n.addRecord
        : context.l10n.editRecord,
    formKey: _formKey,
    dirty: _dirty,
    busy: _busy,
    error: _error?.call(context.l10n),
    submitLabel: context.l10n.save,
    onSubmit: _save,
    onChanged: () => setState(() {}),
    children: [
      DateField(
        label: context.l10n.date,
        value: formatDate(_date),
        onTap: _busy ? null : _pickDate,
      ),
      const SizedBox(height: Spacing.md),
      TextFormField(
        controller: _weight,
        validator: _validateWeight,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: context.l10n.weightOptional,
          suffixText: 'kg',
        ),
      ),
      const SizedBox(height: Spacing.md),
      TextFormField(
        controller: _symptom,
        validator: (v) =>
            (v ?? '').trim().length > 255 ? context.l10n.symptomTooLong : null,
        decoration: InputDecoration(labelText: context.l10n.symptomOptional),
      ),
      const SizedBox(height: Spacing.md),
      TextFormField(
        controller: _memo,
        validator: (v) =>
            (v ?? '').trim().length > 1000 ? context.l10n.memoTooLong : null,
        minLines: 3,
        maxLines: 8,
        decoration: InputDecoration(
          labelText: context.l10n.memoOptional,
          alignLabelWithHint: true,
        ),
      ),
    ],
  );
}
