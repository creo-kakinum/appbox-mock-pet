import 'package:flutter/material.dart';

const kPri = Color(0xFF0B6E7F);
const kAcc = Color(0xFFE8603C);
const kSoft = Color(0xFFE3F2F4);
const kWarn = Color(0xFFFFF4D6);
const kBad = Color(0xFFC23B2B);
const kOk = Color(0xFF1D7F4E);
const kAi = Color(0xFFEFEAFD);
const kAiInk = Color(0xFF5B3FC4);
const kAvatar = [Color(0xFFE8603C), Color(0xFF0B6E7F), Color(0xFF8A5BD6), Color(0xFFC79A1B)];

/// フィードバックに自動で付ける画面ID（各画面の build で設定）
String currentScreen = 'APP-00';

final navKey = GlobalKey<NavigatorState>();
final messengerKey = GlobalKey<ScaffoldMessengerState>();
final shotKey = GlobalKey();

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.bg = kSoft, this.fg = Colors.black87});
  final String text;
  final Color bg;
  final Color fg;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
      );
}

class Section extends StatelessWidget {
  const Section({super.key, this.title, required this.children, this.border});
  final String? title;
  final List<Widget> children;
  final Color? border;
  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16), side: BorderSide(color: border ?? const Color(0xFFD6E1E3))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(title!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ...children,
          ]),
        ),
      );
}

class Notice extends StatelessWidget {
  const Notice(this.child, {super.key, this.color = kWarn});
  final Widget child;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
        child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.black87, fontSize: 14), child: child),
      );
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, this.index, {super.key, this.size = 52});
  final String name;
  final int index;
  final double size;
  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: size / 2,
        backgroundColor: kAvatar[index.abs() % kAvatar.length],
        child: Text(name.isEmpty ? '?' : name.characters.first,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * .38)),
      );
}

/// 診察券のバーコード（モック用の簡易描画。本番は規格に沿ったバーコードを使う）
class BarcodePainter extends CustomPainter {
  BarcodePainter(this.digits);
  final String digits;
  @override
  void paint(Canvas canvas, Size size) {
    final ws = <int>[2, 1];
    for (final c in digits.split('')) {
      final n = int.tryParse(c) ?? 0;
      ws.addAll([1 + (n & 1), 1 + (n >> 1 & 1), 1, 2 - (n >> 2 & 1)]);
    }
    ws.addAll([1, 2]);
    final total = ws.fold<int>(0, (a, b) => a + b) * 2;
    final unit = size.width / total;
    var x = 0.0;
    final p = Paint()..color = Colors.black;
    for (var i = 0; i < ws.length; i++) {
      if (i.isEven) canvas.drawRect(Rect.fromLTWH(x, 0, ws[i] * unit, size.height), p);
      x += ws[i] * unit * 2;
    }
  }

  @override
  bool shouldRepaint(covariant BarcodePainter old) => old.digits != digits;
}

void showToast(String m) {
  messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));
}
