import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../theme/app_theme.dart';
import '../l10n.dart';

/// 読み込み中・エラー（再試行つき）・空・データを切り替える。
/// 引っ張る更新は [pullToRefresh] の画面だけに付ける。自分の操作でしか変わらないデータは、
/// 保存のたびに取り直すので要らない。
/// 再取得に失敗した場合は、データを残して上部に再試行つきの帯を出す（403・404 はデータを消す）。
/// [builder] はスクロール可能な Widget（`AlwaysScrollableScrollPhysics` の ListView など）を返す。
///
/// ```dart
/// AsyncStateView(
///   value: ref.watch(petsProvider),
///   onRefresh: () => ref.refresh(petsProvider.future),
///   isEmpty: (pets) => pets.isEmpty,
///   emptyMessage: context.l10n.noPets,
///   builder: (pets) => ListView(...),
/// )
/// ```
class AsyncStateView<T> extends StatefulWidget {
  const AsyncStateView({
    super.key,
    required this.value,
    required this.onRefresh,
    required this.builder,
    this.pullToRefresh = false,
    this.isEmpty,
    this.emptyMessage,
  });

  final AsyncValue<T> value;

  /// 再試行と、引っ張る更新で呼ぶ。
  final Future<Object?> Function() onRefresh;

  /// 利用者の操作以外でも内容が変わる画面で true にする。
  final bool pullToRefresh;
  final Widget Function(T data) builder;
  final bool Function(T data)? isEmpty;

  /// null なら「データがありません」。
  final String? emptyMessage;

  @override
  State<AsyncStateView<T>> createState() => _AsyncStateViewState<T>();
}

class _AsyncStateViewState<T> extends State<AsyncStateView<T>> {
  bool _hidden = false;

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    _hidden = hidesData(value, wasHidden: _hidden);
    // 表示できるデータがある間は、再取得中も失敗してもデータを消さない
    if (value.hasValue && !_hidden) {
      final data = value.requireValue;
      return Column(
        children: [
          if (value.hasError)
            ErrorBanner(
              errorMessage(context.l10n, value.error!),
              value.isLoading ? null : _refresh,
            ),
          Expanded(
            key: const ValueKey('content'),
            child: _refreshable(
              widget.isEmpty?.call(data) ?? false
                  ? MessageView(
                      message: widget.emptyMessage ?? context.l10n.noData,
                    )
                  : widget.builder(data),
            ),
          ),
        ],
      );
    }
    if (value.hasError && !value.isLoading) {
      return _refreshable(
        MessageView(
          message: errorMessage(context.l10n, value.error!),
          onRetry: _refresh,
        ),
      );
    }
    return Center(
      child: CircularProgressIndicator(semanticsLabel: context.l10n.loading),
    );
  }

  Widget _refreshable(Widget child) => widget.pullToRefresh
      ? RefreshIndicator(onRefresh: _refresh, child: child)
      : child;

  Future<void> _refresh() async {
    try {
      await widget.onRefresh();
    } catch (_) {
      // 失敗は value のエラー状態として表示される
    }
  }
}

/// 403・404 の後は、次に読み込みが成功するまでデータを隠す（通信エラーを挟んでも戻さない）。
bool hidesData(AsyncValue<Object?> value, {required bool wasHidden}) =>
    !keepsData(value.error) ||
    wasHidden && (value.hasError || value.isLoading || !value.hasValue);

/// 再取得の失敗を、残したデータと一緒に知らせる帯。
class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, this.onRetry, {super.key});

  final String message;

  /// 再試行中は null にする（ボタンが無効になる）。
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Material(
        color: colors.errorContainer,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  // 同じ失敗が続いても読み上げられるよう、再試行中は文言を変える
                  onRetry == null ? context.l10n.retrying : message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.onErrorContainer),
                ),
              ),
              TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 中央に説明（と任意の再試行ボタン）を表示する。文字を大きくしてもスクロールできる。
class MessageView extends StatelessWidget {
  const MessageView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(message, textAlign: TextAlign.center),
              if (onRetry != null) ...[
                const SizedBox(height: Spacing.md),
                FilledButton(
                  onPressed: onRetry,
                  child: Text(context.l10n.retry),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
