import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/date/jst.dart';
import '../../core/session/session.dart';
import '../../core/session/user_profile.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/snack.dart';
import 'admin_user_api.dart';

String _roleLabel(UserRole role) => switch (role) {
  UserRole.user => '一般ユーザー',
  UserRole.systemAdmin => 'システム管理者',
};

String _statusLabel(bool suspended) => suspended ? '停止中' : '利用中';

class AdminUserScreen extends ConsumerStatefulWidget {
  const AdminUserScreen({super.key});

  @override
  ConsumerState<AdminUserScreen> createState() => _AdminUserScreenState();
}

class _AdminUserScreenState extends ConsumerState<AdminUserScreen> {
  final _keyword = TextEditingController();
  AdminUserQuery _query = (keyword: '', role: null, suspended: null, page: 0);

  /// 操作中のユーザー。完了するまで他の操作も受け付けない。
  int? _busyId;
  bool _hideList = false;

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  /// 条件を変えると先頭のページに戻る。
  /// 入力中のキーワードも一緒に適用する。
  void _filter({required UserRole? role, required bool? suspended}) => setState(
    () => _query = (
      keyword: _keyword.text.trim(),
      role: role,
      suspended: suspended,
      page: 0,
    ),
  );

  void _goTo(int page) => setState(
    () => _query = (
      keyword: _query.keyword,
      role: _query.role,
      suspended: _query.suspended,
      page: page,
    ),
  );

  Future<void> _run(
    AdminUser user, {
    required String title,
    required String okLabel,
    required String done,
    required Future<void> Function(ApiClient api) action,
  }) async {
    final ok = await showConfirmDialog(
      context,
      title: title,
      message: '対象：${user.nickname}（${user.email}）',
      okLabel: okLabel,
    );
    if (!ok || !mounted || _busyId != null) return;
    setState(() => _busyId = user.id);
    try {
      await action(ref.read(apiClientProvider));
      if (!mounted) return;
      ref.invalidate(adminUsersProvider);
      showSnack(context, done);
    } catch (e) {
      if (!mounted) return;
      showSnack(context, errorMessage(e));
      // 対象や自分の権限が変わっていた場合は一覧を取り直す
      if (const [400, 403, 404, 409].contains(ApiException.from(e).status)) {
        ref.invalidate(adminUsersProvider);
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  void _openFilters() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheetState) {
        Widget group<T>(
          String title,
          T selected,
          Map<T, String> options,
          void Function(T value) apply,
        ) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            Wrap(
              spacing: Spacing.xs,
              runSpacing: Spacing.xs,
              children: [
                for (final option in options.entries)
                  ChoiceChip(
                    label: Text(option.value),
                    selected: option.key == selected,
                    onSelected: (_) {
                      apply(option.key);
                      setSheetState(() {});
                    },
                  ),
              ],
            ),
            const SizedBox(height: Spacing.md),
          ],
        );

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                group<UserRole?>('権限', _query.role, {
                  null: 'すべての権限',
                  for (final r in UserRole.values) r: _roleLabel(r),
                }, (role) => _filter(role: role, suspended: _query.suspended)),
                group<bool?>(
                  '状態',
                  _query.suspended,
                  {
                    null: 'すべての状態',
                    false: _statusLabel(false),
                    true: _statusLabel(true),
                  },
                  (suspended) =>
                      _filter(role: _query.role, suspended: suspended),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('閉じる'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final provider = adminUsersProvider(_query);
    final value = ref.watch(provider);
    _hideList = hidesData(value, wasHidden: _hideList);
    final keepList = value.hasValue && !_hideList;
    final myId = ref.watch(sessionProvider.select((s) => s.user?.userId));
    // 停止や権限変更で最後のページが空になったら、有効な最後のページへ移る
    ref.listen(provider, (_, next) {
      final data = next.value;
      if (next.isLoading || next.hasError || data == null) return;
      if (data.users.isEmpty &&
          _query.page > 0 &&
          _query.page >= data.totalPages) {
        _goTo(max(0, data.totalPages - 1));
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('ユーザー管理'),
        actions: [
          IconButton(
            tooltip: '絞り込み',
            icon: const Icon(Icons.filter_list),
            onPressed: _openFilters,
          ),
        ],
      ),
      body: SafeArea(
        // 横向きでキーボードを出しても使えるように、検索欄も一覧と一緒にスクロールする
        child: RefreshIndicator(
          onRefresh: () async {
            try {
              ref.invalidate(provider);
              await ref.read(provider.future);
            } catch (_) {
              // 失敗は一覧の位置に表示される
            }
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverList.list(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(Spacing.md),
                    child: TextField(
                      controller: _keyword,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _filter(
                        role: _query.role,
                        suspended: _query.suspended,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'メール・ニックネーム',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  if (_query.role != null || _query.suspended != null)
                    Wrap(
                      spacing: Spacing.xs,
                      children: [
                        if (_query.role case final role?)
                          InputChip(
                            label: Text(_roleLabel(role)),
                            deleteButtonTooltipMessage: '権限の絞り込みを解除',
                            onDeleted: () => _filter(
                              role: null,
                              suspended: _query.suspended,
                            ),
                          ),
                        if (_query.suspended case final suspended?)
                          InputChip(
                            label: Text(_statusLabel(suspended)),
                            deleteButtonTooltipMessage: '状態の絞り込みを解除',
                            onDeleted: () =>
                                _filter(role: _query.role, suspended: null),
                          ),
                      ],
                    ),
                ],
              ),
              // 再取得に失敗しても一覧は消さず（403 を除く）、スクロール中も見える帯で知らせる
              if (keepList && value.hasError)
                PinnedHeaderSliver(
                  child: ErrorBanner(
                    errorMessage(value.error!),
                    value.isLoading ? null : () => ref.invalidate(provider),
                  ),
                ),
              ...value.when(
                skipLoadingOnRefresh: keepList,
                skipError: keepList,
                loading: () => const [
                  _Centered(CircularProgressIndicator(semanticsLabel: '読み込み中')),
                ],
                error: (error, _) => [
                  _Centered(
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(errorMessage(error), textAlign: TextAlign.center),
                        const SizedBox(height: Spacing.md),
                        FilledButton(
                          onPressed: () => ref.invalidate(provider),
                          child: const Text('再試行'),
                        ),
                      ],
                    ),
                  ),
                ],
                data: (data) => data.users.isEmpty
                    ? const [_Centered(Text('該当するユーザーはいません。'))]
                    : [_list(data, myId)],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(AdminUserPage data, int? myId) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
      sliver: SliverList.list(
        children: [
          Text('該当 ${data.total}名'),
          for (final user in data.users) _card(user, isSelf: user.id == myId),
          if (data.totalPages > 1)
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Spacing.md,
              children: [
                TextButton(
                  onPressed: _query.page > 0
                      ? () => _goTo(_query.page - 1)
                      : null,
                  child: const Text('前へ'),
                ),
                Text('${_query.page + 1} / ${data.totalPages}'),
                TextButton(
                  onPressed: _query.page + 1 < data.totalPages
                      ? () => _goTo(_query.page + 1)
                      : null,
                  child: const Text('次へ'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _card(AdminUser user, {required bool isSelf}) {
    final suspended = user.isSuspended;
    final newRole = user.role == UserRole.user
        ? UserRole.systemAdmin
        : UserRole.user;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSelf ? '${user.nickname}（自分）' : user.nickname,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(user.email),
                Text('${_roleLabel(user.role)}・${_statusLabel(suspended)}'),
                Text(
                  '登録日 ${formatDateTimeJst(user.createdAt).substring(0, 10)}',
                ),
              ],
            ),
          ),
          // 自分自身の停止・権限変更はAPIでも禁止（USER-005）
          if (_busyId == user.id)
            const CircularProgressIndicator(semanticsLabel: '処理中')
          else if (!isSelf)
            PopupMenuButton<VoidCallback>(
              tooltip: '${user.nickname}の操作',
              enabled: _busyId == null,
              onSelected: (action) => action(),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: () => _run(
                    user,
                    title: suspended ? '停止を解除しますか？' : 'アカウントを停止しますか？',
                    okLabel: suspended ? '停止解除' : '停止する',
                    done: suspended ? '停止を解除しました。' : 'アカウントを停止しました。',
                    action: (api) => suspended
                        ? api.activateUser(user.id)
                        : api.suspendUser(user.id),
                  ),
                  child: Text(suspended ? '停止を解除' : 'アカウントを停止'),
                ),
                PopupMenuItem(
                  value: () => _run(
                    user,
                    title: '権限を「${_roleLabel(newRole)}」に変更しますか？',
                    okLabel: '変更する',
                    done: '権限を変更しました。',
                    action: (api) => api.changeUserRole(user.id, newRole),
                  ),
                  child: Text('${_roleLabel(newRole)}に変更'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => SliverFillRemaining(
    hasScrollBody: false,
    child: Padding(
      padding: const EdgeInsets.all(Spacing.lg),
      child: Center(child: child),
    ),
  );
}
