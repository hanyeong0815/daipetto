/// 接種日までの日数を言葉にする（負の値は超過）。
String dueLabel(int days) => switch (days) {
  < 0 => '${-days}日超過',
  0 => '今日',
  _ => 'あと$days日',
};
