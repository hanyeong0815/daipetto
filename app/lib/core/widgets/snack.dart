import 'package:flutter/material.dart';

/// 表示中のものを差し替えてスナックバーを出す。
void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
