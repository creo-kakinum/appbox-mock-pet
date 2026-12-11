import 'dart:async';

import 'package:flutter/material.dart';

import '../data/store.dart';
import 'common.dart';

/// APP-SP スプラッシュ画面（起動時に約1.8秒表示）
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) StoreScope.read(context).endSplash();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-SP スプラッシュ';
    final fade = CurvedAnimation(parent: anim, curve: Curves.easeOut);
    final scale = Tween<double>(begin: .82, end: 1).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack));
    return Scaffold(
      backgroundColor: kPri,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0B6E7F), Color(0xFF0F4B57)]),
        ),
        child: SafeArea(
          child: Stack(children: [
            Center(
              child: FadeTransition(
                opacity: fade,
                child: ScaleTransition(
                  scale: scale,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 24, offset: Offset(0, 10))],
                      ),
                      child: Stack(alignment: Alignment.center, children: [
                        const Text('さ', style: TextStyle(fontSize: 56, fontWeight: FontWeight.w800, color: kPri)),
                        Positioned(
                          right: 14,
                          bottom: 12,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(color: kAcc, shape: BoxShape.circle),
                            child: const Icon(Icons.pets, color: Colors.white, size: 18),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 22),
                    const Text('さくら動物病院', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 2)),
                    const SizedBox(height: 6),
                    const Text('会員アプリ', style: TextStyle(color: Colors.white70, fontSize: 15, letterSpacing: 4)),
                  ]),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 40,
              child: FadeTransition(
                opacity: fade,
                child: const Column(children: [
                  SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white70)),
                  SizedBox(height: 14),
                  Text('ペットの予防と予約を、もっとかんたんに', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
