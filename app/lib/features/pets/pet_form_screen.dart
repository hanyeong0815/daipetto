import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/date/jst.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/snack.dart';
import '../analysis/analysis_api.dart';
import '../health/record_form_page.dart';
import '../notifications/notification_api.dart';
import 'pet_api.dart';
import 'pet_face.dart';
import 'pet_format.dart';
import '../../core/l10n.dart';
import '../../core/widgets/revalidate_on_locale_change.dart';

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
  Object? _loadError;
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
      if (mounted) setState(() => _loadError = e);
    }
  }

  Future<void> _pickBirthDate() async {
    final first = DateTime.utc(1900);
    final today = todayJst();
    final current = _birthDate == null ? today : parseDate(_birthDate!);
    final picked = await showDatePicker(
      context: context,
      builder: datePickerBuilder,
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
      showSnack(context, context.l10n.checkInput);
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
      showSnack(
        context,
        petId == null ? context.l10n.petRegistered : context.l10n.saved,
      );
      context.canPop() ? context.pop() : context.go('/pets');
    } catch (e) {
      if (!mounted) return;
      final error = ApiException.from(e);
      if (error.status == 404 || error.status == 409) {
        ref.invalidate(petsProvider);
      }
      setState(() => _saving = false);
      showSnack(context, error.message(context.l10n));
    }
  }

  Future<void> _confirmDiscard() async {
    final discard = await showConfirmDialog(
      context,
      title: context.l10n.discardTitle,
      okLabel: context.l10n.discardOk,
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
        appBar: AppBar(
          title: Text(
            petId == null
                ? context.l10n.petNewTitle
                : context.l10n.petEditTitle,
          ),
        ),
        body: SafeArea(
          child: loadError != null
              ? MessageView(
                  message: errorMessage(context.l10n, loadError),
                  onRetry: _load,
                )
              : !_loaded
              ? Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: context.l10n.loading,
                  ),
                )
              : _form(),
        ),
      ),
    );
  }

  Widget _groupLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: Spacing.xs),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );

  double _tileWidth(double width) {
    final columns = MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 2 : 3;
    return (width - Spacing.xs * (columns - 1)) / columns - 14;
  }

  /// 種類は絵から選ぶ。選択中は塗りの強調色とチェックで示す。
  Widget _typeChoice() => LayoutBuilder(
    builder: (context, box) => Wrap(
      spacing: Spacing.xs,
      runSpacing: Spacing.xs,
      children: [
        for (final type in PetType.values)
          ChoiceChip(
            showCheckmark: false,
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
            labelPadding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            label: SizedBox(
              // 3列（文字を大きくしたら2列）で同じ幅にする。14 は枠と内側の余白
              width: _tileWidth(box.maxWidth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PetFace(type, size: 60),
                  const SizedBox(height: 4),
                  // 縮めた名前でも高さは変えず、枠の高さをそろえる
                  SizedBox(
                    height: MediaQuery.textScalerOf(context).scale(22),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_type == type) ...[
                          Icon(
                            Icons.check_circle,
                            size: 16,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                          const SizedBox(width: 4),
                        ],
                        // 長い名前は途中で折らずに縮める
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(type.label(context.l10n)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            selected: _type == type,
            onSelected: (_) => setState(() {
              _type = type;
              _rawType = null;
            }),
          ),
      ],
    ),
  );

  Widget _form() {
    const gap = SizedBox(height: Spacing.md);
    final birthDate = _birthDate;
    final l10n = context.l10n;
    // ListView は画面外の欄を検証しないので、SingleChildScrollView を使う
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Spacing.md),
      child: Form(
        key: _formKey,
        onChanged: () => setState(() {}),
        child: RevalidateOnLocaleChange(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _groupLabel(l10n.petType),
                    _typeChoice(),
                    if (_rawType != null) Text(l10n.unsupportedValue),
                    gap,
                    TextFormField(
                      controller: _name,
                      maxLength: 50,
                      decoration: InputDecoration(
                        labelText: l10n.nameRequiredLabel,
                      ),
                      validator: (value) {
                        final name = value!.trim();
                        if (name.isEmpty) return context.l10n.nameRequired;
                        return name.length > 50
                            ? context.l10n.nameTooLong
                            : null;
                      },
                    ),
                    gap,
                    TextFormField(
                      controller: _breed,
                      maxLength: 100,
                      decoration: InputDecoration(labelText: l10n.breed),
                      validator: (value) => value!.trim().length > 100
                          ? context.l10n.breedTooLong
                          : null,
                    ),
                    gap,
                    Row(
                      children: [
                        Expanded(
                          child: DateField(
                            label: l10n.birthDate,
                            value: birthDate ?? l10n.unset,
                            onTap: _pickBirthDate,
                          ),
                        ),
                        if (birthDate != null)
                          IconButton(
                            tooltip: l10n.clearBirthDate,
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() => _birthDate = null),
                          ),
                      ],
                    ),
                    gap,
                    _groupLabel(l10n.gender),
                    Wrap(
                      spacing: Spacing.xs,
                      runSpacing: Spacing.xs,
                      children: [
                        for (final gender in [...PetGender.values, null])
                          ChoiceChip(
                            label: Text(gender?.label(l10n) ?? l10n.unset),
                            selected: _gender == gender,
                            onSelected: (_) => setState(() {
                              _gender = gender;
                              _rawGender = null;
                            }),
                          ),
                      ],
                    ),
                    if (_rawGender != null) Text(l10n.unsupportedValue),
                    gap,
                    TextFormField(
                      controller: _weight,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.weight,
                        suffixText: 'kg',
                      ),
                      validator: (value) =>
                          value!.trim().isEmpty || parseWeight(value) != null
                          ? null
                          : context.l10n.petWeightInvalid,
                    ),
                    gap,
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.neutered),
                      value: _neutered,
                      onChanged: (value) => setState(() => _neutered = value),
                    ),
                    gap,
                    TextFormField(
                      controller: _microchip,
                      maxLength: 15,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        // 文字を大きくしても項目名を切らない
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(l10n.microchip),
                        ),
                      ),
                      validator: (value) => value!.trim().length > 15
                          ? context.l10n.microchipTooLong
                          : null,
                    ),
                    gap,
                  ],
                ),
              ),
              const SizedBox(height: Spacing.xs),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(
                  _saving
                      ? l10n.sendingText
                      : widget.petId == null
                      ? l10n.register
                      : l10n.saveAction,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
