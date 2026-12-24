import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/date/jst.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/snack.dart';
import '../analysis/analysis_api.dart';
import '../notifications/notification_api.dart';
import 'pet_api.dart';
import 'pet_format.dart';

const _keptHint = '登録済みの値はこのアプリで未対応です。選び直さなければそのまま保存します。';

class PetFormScreen extends ConsumerStatefulWidget {
  const PetFormScreen({super.key, this.petId});

  /// null なら新規登録。
  final int? petId;

  @override
  ConsumerState<PetFormScreen> createState() => _PetFormScreenState();
}

class _PetFormScreenState extends ConsumerState<PetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _breed = TextEditingController();
  final _weight = TextEditingController();
  final _microchip = TextEditingController();
  PetType _type = PetType.dog;
  PetGender? _gender;
  // 未対応の値。選び直すまで保持する
  String? _rawType;
  String? _rawGender;
  String? _birthDate;
  bool _neutered = false;

  bool _loaded = false;
  String? _loadError;
  bool _saving = false;
  late Object _initial = _snapshot;

  Object get _snapshot => (
    _name.text,
    _type,
    _breed.text,
    _birthDate,
    _gender,
    _rawType,
    _rawGender,
    _weight.text,
    _neutered,
    _microchip.text,
  );

  bool get _dirty => _loaded && _snapshot != _initial;

  @override
  void initState() {
    super.initState();
    if (widget.petId == null) {
      _loaded = true;
      _initial = _snapshot;
    } else {
      Future.microtask(_load);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _breed.dispose();
    _weight.dispose();
    _microchip.dispose();
    super.dispose();
  }

  /// 更新は全項目の置き換えなので、取り直した詳細から一度だけ入力欄を埋める。
  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loadError = null);
    try {
      final pet = await ref.refresh(petProvider(widget.petId!).future);
      if (!mounted) return;
      setState(() {
        _name.text = pet.name;
        _type = pet.type;
        _breed.text = pet.breed ?? '';
        _birthDate = pet.birthDate;
        _gender = pet.gender;
        _rawType = pet.rawType;
        _rawGender = pet.rawGender;
        final weight = pet.weight;
        _weight.text = weight == null ? '' : formatWeight(weight);
        _neutered = pet.neutered;
        _microchip.text = pet.microchipNumber ?? '';
        _initial = _snapshot;
        _loaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = errorMessage(e));
    }
  }

  Future<void> _pickBirthDate() async {
    final first = DateTime.utc(1900);
    final today = todayJst();
    final current = _birthDate == null ? today : parseDate(_birthDate!);
    final picked = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: today,
      currentDate: today,
      initialDate: current.isAfter(today)
          ? today
          : current.isBefore(first)
          ? first
          : current,
    );
    if (picked != null && mounted) {
      setState(() => _birthDate = formatDate(picked));
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) {
      showSnack(context, '入力内容を確認してください。');
      return;
    }
    final breed = _breed.text.trim();
    final microchip = toHalfWidth(_microchip.text.trim());
    final pet = Pet(
      name: _name.text.trim(),
      type: _type,
      birthDate: _birthDate,
      gender: _gender,
      rawType: _rawType,
      rawGender: _rawGender,
      weight: parseWeight(_weight.text),
      breed: breed.isEmpty ? null : breed,
      neutered: _neutered,
      microchipNumber: microchip.isEmpty ? null : microchip,
    );
    setState(() => _saving = true);
    final petId = widget.petId;
    try {
      final api = ref.read(apiClientProvider);
      if (petId == null) {
        await api.createPet(pet);
      } else {
        await api.updatePet(petId, pet);
      }
      if (!mounted) return;
      ref.invalidate(petsProvider);
      if (petId != null) {
        ref.invalidate(petProvider(petId));
        ref.invalidate(weightTrendProvider(petId));
        ref.invalidate(healthScoreProvider(petId));
        ref.invalidate(nextVaccinationsProvider(petId));
        ref.invalidate(notificationsProvider);
      }
      showSnack(context, petId == null ? 'ペットを登録しました。' : '保存しました。');
      context.canPop() ? context.pop() : context.go('/pets');
    } catch (e) {
      if (!mounted) return;
      final error = ApiException.from(e);
      if (error.status == 404 || error.status == 409) {
        ref.invalidate(petsProvider);
      }
      setState(() => _saving = false);
      showSnack(context, error.message);
    }
  }

  Future<void> _confirmDiscard() async {
    final discard = await showConfirmDialog(
      context,
      title: '入力内容を破棄しますか？',
      okLabel: '破棄する',
    );
    if (discard && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final petId = widget.petId;
    // 読み込み中に詳細が破棄されないように購読しておく（入力欄には反映しない）
    if (petId != null) ref.listen(petProvider(petId), (_, _) {});
    final loadError = _loadError;
    return PopScope(
      canPop: !_saving && !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(petId == null ? 'ペット登録' : 'ペット編集')),
        body: SafeArea(
          child: loadError != null
              ? MessageView(message: loadError, onRetry: _load)
              : !_loaded
              ? const Center(
                  child: CircularProgressIndicator(semanticsLabel: '読み込み中'),
                )
              : _form(),
        ),
      ),
    );
  }

  Widget _form() {
    const gap = SizedBox(height: Spacing.md);
    final birthDate = _birthDate;
    // ListView は画面外の欄を検証しないので、SingleChildScrollView を使う
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Spacing.md),
      child: Form(
        key: _formKey,
        onChanged: () => setState(() {}),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              maxLength: 50,
              decoration: const InputDecoration(labelText: '名前（必須）'),
              validator: (value) {
                final name = value!.trim();
                if (name.isEmpty) return '名前を入力してください。';
                return name.length > 50 ? '名前は50文字以内で入力してください。' : null;
              },
            ),
            gap,
            const Text('種類'),
            Wrap(
              spacing: Spacing.xs,
              children: [
                for (final type in PetType.values)
                  ChoiceChip(
                    label: Text(type.label),
                    selected: _type == type,
                    onSelected: (_) => setState(() {
                      _type = type;
                      _rawType = null;
                    }),
                  ),
              ],
            ),
            if (_rawType != null) const Text(_keptHint),
            gap,
            TextFormField(
              controller: _breed,
              maxLength: 100,
              decoration: const InputDecoration(labelText: '品種'),
              validator: (value) =>
                  value!.trim().length > 100 ? '品種は100文字以内で入力してください。' : null,
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickBirthDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: '生年月日'),
                      child: Text(birthDate ?? '未設定'),
                    ),
                  ),
                ),
                if (birthDate != null)
                  IconButton(
                    tooltip: '生年月日をクリア',
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(() => _birthDate = null),
                  ),
              ],
            ),
            gap,
            const Text('性別'),
            Wrap(
              spacing: Spacing.xs,
              children: [
                for (final gender in [...PetGender.values, null])
                  ChoiceChip(
                    label: Text(gender?.label ?? '未設定'),
                    selected: _gender == gender,
                    onSelected: (_) => setState(() {
                      _gender = gender;
                      _rawGender = null;
                    }),
                  ),
              ],
            ),
            if (_rawGender != null) const Text(_keptHint),
            gap,
            TextFormField(
              controller: _weight,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: '体重',
                suffixText: 'kg',
              ),
              validator: (value) =>
                  value!.trim().isEmpty || parseWeight(value) != null
                  ? null
                  : '体重は整数3桁・小数2桁までの0以上の数値で入力してください。',
            ),
            gap,
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('不妊手術済み'),
              value: _neutered,
              onChanged: (value) => setState(() => _neutered = value),
            ),
            gap,
            TextFormField(
              controller: _microchip,
              maxLength: 15,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'マイクロチップ番号'),
              validator: (value) => value!.trim().length > 15
                  ? 'マイクロチップ番号は15文字以内で入力してください。'
                  : null,
            ),
            gap,
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(
                _saving
                    ? '送信中…'
                    : widget.petId == null
                    ? '登録する'
                    : '保存する',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
