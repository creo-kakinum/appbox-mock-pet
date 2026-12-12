/// 日付は 'yyyy-MM-dd' の文字列で扱う（保存・比較・モックの日付操作を簡単にするため）。
DateTime parseDay(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

String fmtDay(DateTime x) =>
    '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';

String realToday() => fmtDay(DateTime.now());

String addDays(String s, int n) {
  final x = parseDay(s);
  return fmtDay(DateTime(x.year, x.month, x.day + n));
}

int diffDays(String a, String b) =>
    (parseDay(b).difference(parseDay(a)).inHours / 24).round();

/// DateTime.weekday（1=月 … 7=日）の順
const weekdayJa = ['月', '火', '水', '木', '金', '土', '日'];

/// 12/26(土) の形
String jd(String s) {
  final x = parseDay(s);
  return '${x.month}/${x.day}(${weekdayJa[x.weekday - 1]})';
}

/// DateTime.weekday（1=月 … 7=日）
int weekdayOf(String s) => parseDay(s).weekday;

String nowHm() {
  final n = DateTime.now();
  return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
}

/// "HH:MM" に分を足す
String addMin(String hm, int n) {
  final p = hm.split(':');
  final x = int.parse(p[0]) * 60 + int.parse(p[1]) + n;
  return '${(x ~/ 60).toString().padLeft(2, '0')}:${(x % 60).toString().padLeft(2, '0')}';
}
