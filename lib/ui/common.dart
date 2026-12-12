import 'package:flutter/material.dart';

import '../data/models.dart';

const kPri = Color(0xFF0B6E7F);
const kAcc = Color(0xFFE8603C);
const kSoft = Color(0xFFE3F2F4);
const kWarn = Color(0xFFFFF4D6);
const kBad = Color(0xFFC23B2B);
const kOk = Color(0xFF1D7F4E);
const kAi = Color(0xFFEFEAFD);
const kAiInk = Color(0xFF5B3FC4);
const kBg = Color(0xFFF1F5F5);
const kInk = Color(0xFF1B2B30);
const kMute = Color(0xFF5F7378);
const kLine = Color(0xFFE4ECEE);
const kShadow = [
  BoxShadow(color: Color(0x0F0E3038), blurRadius: 2, offset: Offset(0, 1)),
  BoxShadow(color: Color(0x240E3038), blurRadius: 24, spreadRadius: -12, offset: Offset(0, 8)),
];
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
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: kShadow,
          border: border == null ? null : Border.all(color: border!, width: 1.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(title!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
            ),
          ...children,
        ]),
      );
}

/// 小見出し（ホームのグループ見出しなど）
class SecHead extends StatelessWidget {
  const SecHead(this.text, {super.key, this.action, this.onTap});
  final String text;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kInk))),
          if (action != null)
            GestureDetector(onTap: onTap, child: Text(action!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kPri))),
        ]),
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


/// ペットのイラスト（犬・猫の顔。毛色はペットごとに変わる）
class PetAvatar extends StatelessWidget {
  const PetAvatar(this.pet, {super.key, this.size = 52, this.ring});
  final Pet? pet;
  final double size;
  final Color? ring;
  @override
  Widget build(BuildContext context) {
    final p = pet;
    if (p == null) return Avatar('?', 0, size: size);
    final w = CustomPaint(size: Size.square(size), painter: PetFacePainter(id: p.id, cat: p.sp == '猫'));
    if (ring == null) return w;
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ring!, width: 2.5)),
      child: w,
    );
  }
}

class PetFacePainter extends CustomPainter {
  PetFacePainter({required this.id, required this.cat});
  final String id;
  final bool cat;
  static const _pal = [
    [Color(0xFFF2C48D), Color(0xFFD9955A), false],
    [Color(0xFFEFE6DA), Color(0xFFB8875F), false],
    [Color(0xFFD9A066), Color(0xFF8C5A32), false],
    [Color(0xFFC9CED6), Color(0xFF7D8794), false],
    [Color(0xFFF6E7CB), Color(0xFFD8B07A), false],
    [Color(0xFF46403E), Color(0xFF26211F), true],
  ];
  @override
  void paint(Canvas canvas, Size size) {
    var h = 0;
    for (final c in id.codeUnits) {
      h = (h * 31 + c) & 0xFFFFFFFF;
    }
    final pal = _pal[h % _pal.length];
    final fur = pal[0] as Color, ear = pal[1] as Color, dark = pal[2] as bool;
    final eye = dark ? Colors.white : const Color(0xFF2B2522);
    canvas.scale(size.width / 64);
    Paint f(Color c) => Paint()..color = c..isAntiAlias = true;
    canvas.drawCircle(const Offset(32, 32), 32, f(cat ? const Color(0xFFFFE9E2) : const Color(0xFFE3F2F4)));
    if (cat) {
      canvas.drawPath(Path()..moveTo(13, 24)..lineTo(17, 7)..lineTo(28, 17)..close(), f(ear));
      canvas.drawPath(Path()..moveTo(51, 24)..lineTo(47, 7)..lineTo(36, 17)..close(), f(ear));
      canvas.drawPath(Path()..moveTo(16.5, 20)..lineTo(18, 11)..lineTo(24, 17)..close(), f(const Color(0xB3F3B3A6)));
      canvas.drawPath(Path()..moveTo(47.5, 20)..lineTo(46, 11)..lineTo(40, 17)..close(), f(const Color(0xB3F3B3A6)));
      canvas.drawCircle(const Offset(32, 35), 20, f(fur));
      final wk = Paint()
        ..color = dark ? const Color(0xFF999999) : const Color(0xFF8A7B70)
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(18, 38), const Offset(9, 38), wk);
      canvas.drawLine(const Offset(18, 42), const Offset(10, 44.5), wk);
      canvas.drawLine(const Offset(46, 38), const Offset(55, 38), wk);
      canvas.drawLine(const Offset(46, 42), const Offset(54, 44.5), wk);
    } else {
      for (final (x, a) in [(13.5, 0.28), (50.5, -0.28)]) {
        canvas.save();
        canvas.translate(x, 31);
        canvas.rotate(a);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 15, height: 27), f(ear));
        canvas.restore();
      }
      canvas.drawCircle(const Offset(32, 34), 20, f(fur));
      canvas.drawOval(Rect.fromCenter(center: const Offset(32, 42), width: 19, height: 15),
          f((dark ? const Color(0xFF6A6462) : Colors.white).withValues(alpha: .6)));
    }
    canvas.drawCircle(const Offset(25, 32), 2.7, f(eye));
    canvas.drawCircle(const Offset(39, 32), 2.7, f(eye));
    final hl = f(dark ? const Color(0xFF46403E) : Colors.white);
    canvas.drawCircle(const Offset(25.9, 31.1), .8, hl);
    canvas.drawCircle(const Offset(39.9, 31.1), .8, hl);
    canvas.drawPath(Path()..moveTo(29.3, 38.6)..lineTo(34.7, 38.6)..lineTo(32, 41.7)..close(),
        f(dark ? const Color(0xFFF2A0A0) : const Color(0xFF3B2F2A)));
    final m = Paint()
      ..color = eye
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(32, 41.7), const Offset(32, 43.5), m);
    canvas.drawPath(Path()..moveTo(32, 43.5)..quadraticBezierTo(29.5, 45.6, 27.3, 43.7), m);
    canvas.drawPath(Path()..moveTo(32, 43.5)..quadraticBezierTo(34.5, 45.6, 36.7, 43.7), m);
  }

  @override
  bool shouldRepaint(PetFacePainter old) => old.id != id || old.cat != cat;
}


/// アプリのロゴ（角丸の「さ」）
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 30});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * .3),
          gradient: const LinearGradient(colors: [Color(0xFF0E8A9C), kPri], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Text('さ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * .52)),
      );
}
