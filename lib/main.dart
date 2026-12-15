import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/dates.dart';
import 'core/env.dart';
import 'data/data_source.dart';
import 'data/store.dart';
import 'ui/common.dart';
import 'ui/gate_pages.dart';
import 'ui/panel.dart';
import 'ui/voice_pages.dart';
import 'ui/splash.dart';
import 'ui/tabs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // データの取得先はここで差し替える（REQ-VET-028）
  final store = AppStore(LocalDataSource());
  await store.init();
  // Web版：受付のQR（…#join-c1）から開かれたとき、その病院の会員登録へ進む
  final m = RegExp(r'join-(c\d)').firstMatch(Uri.base.fragment);
  if (m != null) store.pendingJoin = m.group(1);
  runApp(VetApp(store: store));
}

class VetApp extends StatefulWidget {
  const VetApp({super.key, required this.store});
  final AppStore store;
  @override
  State<VetApp> createState() => _VetAppState();
}

class _VetAppState extends State<VetApp> {
  StreamSubscription<String>? sub;
  @override
  void initState() {
    super.initState();
    sub = widget.store.toasts.listen(showToast);
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: widget.store,
      child: MaterialApp(
        title: 'さくら動物病院',
        debugShowCheckedModeBanner: false,
        navigatorKey: navKey,
        scaffoldMessengerKey: messengerKey,
        locale: const Locale('ja'),
        supportedLocales: const [Locale('ja')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: buildTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(StoreScope.of(context).s.fontScale)),
          child: AppFrame(child: child ?? const SizedBox()),
        ),
        home: const RootGate(),
      ),
    );
  }
}

/// 同意 → 通知許可 → ログイン → 本体 の順に表示を切り替える
class RootGate extends StatelessWidget {
  const RootGate({super.key});
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    if (st.splash) return const SplashPage();
    if (st.meDeleted) return const DeletedPage();
    final o = st.me;
    if (o == null) {
      return switch (st.authView) {
        'signup' => const SignupPage(),
        'login' => const LoginPage(),
        _ => const WelcomePage(),
      };
    }
    if (o.consentVer < st.s.termsVer) return const ConsentPage();
    if (o.notif == 'unset') return const NotifPage();
    final join = st.pendingJoin;
    if (join != null) {
      st.pendingJoin = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => st.joinClinic(join));
    }
    return const Shell();
  }
}

/// 全画面共通の枠：モック表示（REQ-027）・アプリ内通知バナー・フィードバック（REQ-025）
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final n = st.push;
    return Material(
      color: Colors.white,
      child: Column(children: [
        if (isMock) const MockBar(),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: isMock,
            child: PhoneShell(child: Stack(children: [
              RepaintBoundary(key: shotKey, child: child),
              if (n != null)
                Positioned(
                  left: 10,
                  right: 10,
                  top: 8,
                  child: GestureDetector(
                    onTap: () {
                      navKey.currentState?.popUntil((r) => r.isFirst);
                      openNoteTarget(context, st, n);
                    },
                    child: Material(
                      elevation: 10,
                      borderRadius: BorderRadius.circular(18),
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(color: kPri, borderRadius: BorderRadius.circular(10)),
                            alignment: Alignment.center,
                            child: const Text('さ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black87)),
                              Text(n.body, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                              const Text('今・タップして開く', style: TextStyle(fontSize: 11, color: Colors.black45)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
            ])),
          ),
        ),
      ]),
    );
  }
}


/// デザインシステム：白いカード＋柔らかい影、大きめの角丸、見出しは丸ゴシック（M PLUS Rounded 1c）、本文は Noto Sans JP
ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: kPri, primary: kPri, secondary: kAcc, surface: Colors.white),
    scaffoldBackgroundColor: kBg,
  );
  final body = GoogleFonts.notoSansJpTextTheme(base.textTheme).apply(bodyColor: kInk, displayColor: kInk);
  TextStyle? r(TextStyle? s) => s == null ? null : GoogleFonts.mPlusRounded1c(textStyle: s, fontWeight: FontWeight.w800);
  final text = body.copyWith(
    displaySmall: r(body.displaySmall),
    headlineSmall: r(body.headlineSmall),
    headlineMedium: r(body.headlineMedium),
    titleLarge: r(body.titleLarge),
  );
  const shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14)));
  final btnText = GoogleFonts.mPlusRounded1c(fontWeight: FontWeight.w800, fontSize: 15);
  return base.copyWith(
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: kInk,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: const IconThemeData(color: kPri),
      actionsIconTheme: const IconThemeData(color: kPri),
      shape: const Border(bottom: BorderSide(color: kLine)),
      titleTextStyle: GoogleFonts.mPlusRounded1c(fontSize: 18, fontWeight: FontWeight.w800, color: kInk),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: kSoft,
      height: 66,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: s.contains(WidgetState.selected) ? kPri : kMute)),
      iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? kPri : kMute, size: 24)),
    ),
    cardTheme: const CardThemeData(color: Colors.white, surfaceTintColor: Colors.transparent, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18)))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: shape, textStyle: btnText, minimumSize: const Size(0, 44))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(shape: shape, textStyle: btnText, minimumSize: const Size(0, 44), side: const BorderSide(color: kLine), backgroundColor: Colors.white)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: btnText.copyWith(fontSize: 14))),
    chipTheme: base.chipTheme.copyWith(shape: const StadiumBorder(), side: const BorderSide(color: kLine)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kPri, width: 2)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(style: SegmentedButton.styleFrom(selectedBackgroundColor: kSoft, selectedForegroundColor: kPri, side: const BorderSide(color: kLine))),
    dividerTheme: const DividerThemeData(color: kLine, space: 1),
    listTileTheme: const ListTileThemeData(iconColor: kPri),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    dialogTheme: DialogThemeData(backgroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.white, showDragHandle: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
  );
}


/// モック用の操作を1行に集約したバー（モック表示・ユーザー切替・管理Web・日付・シナリオ操作）
class MockBar extends StatelessWidget {
  const MockBar({super.key});
  static const adminUrl = 'https://creo-kakinum.github.io/appbox-mock-pet/html-mock/#admin';
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final cur = st.me;
    final nt = st.nextTrigger();
    Widget ib(IconData i, String tip, VoidCallback f) => Padding(
          padding: const EdgeInsets.only(left: 6),
          child: Tooltip(
            message: tip,
            child: Material(
              color: Colors.black.withValues(alpha: .18),
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: f,
                child: SizedBox(width: 32, height: 32, child: Icon(i, color: Colors.white, size: 18)),
              ),
            ),
          ),
        );
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFEF6A4C), kAcc])),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(children: [
              Tooltip(
                message: '検証用のモックです。実在の氏名・電話番号・普段使いのパスワードは入力しないでください。',
                triggerMode: TooltipTriggerMode.tap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(7)),
                  child: const Text('モック', style: TextStyle(color: Color(0xFFD9532F), fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: PopupMenuButton<String>(
                  tooltip: 'モックのユーザーを切り替える',
                  onSelected: (v) => st.mockSwitch(v.isEmpty ? null : v),
                  itemBuilder: (_) => [
                    for (final o in st.appUsers)
                      CheckedPopupMenuItem(value: o.id, checked: cur?.id == o.id, child: Text(o.name)),
                    const PopupMenuDivider(),
                    CheckedPopupMenuItem(value: '', checked: cur == null, child: const Text('未ログイン（はじめの画面）')),
                  ],
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.only(left: 8, right: 4),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .18), borderRadius: BorderRadius.circular(10)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.person_outline, color: Colors.white, size: 16),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(cur?.name ?? '未ログイン',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                      const Icon(Icons.arrow_drop_down, color: Colors.white, size: 18),
                    ]),
                  ),
                ),
              ),
              const Spacer(),
              Text(jd(st.today), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              ib(Icons.fast_forward_rounded, nt == null ? '日付を1日進める' : '次の通知日（${jd(nt.d)}）まで進める', () => st.advance(nt?.n ?? 1)),
              ib(Icons.desktop_windows_outlined, '管理Webを開く', () => launchUrl(Uri.parse(adminUrl), mode: LaunchMode.externalApplication)),
              ib(Icons.tune_rounded, 'シナリオ操作パネル',
                  () => navKey.currentState?.push(MaterialPageRoute(builder: (_) => const ScenarioPanelPage()))),
            ]),
          ),
        ),
      ),
    );
  }
}


/// PCなど広い画面ではスマホの枠に入れて中央に表示し、スマホではそのまま全画面（ネイティブアプリと同じ見た目）
class PhoneShell extends StatelessWidget {
  const PhoneShell({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width < 900) return child;
    return ColoredBox(
      color: const Color(0xFFE3ECEE),
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: Container(
            width: 414,
            height: 846,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0C1416),
              borderRadius: BorderRadius.circular(46),
              boxShadow: const [BoxShadow(color: Color(0x55002832), blurRadius: 60, spreadRadius: -30, offset: Offset(0, 30))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(34),
              child: MediaQuery(
                data: mq.copyWith(size: const Size(390, 822), padding: EdgeInsets.zero, viewPadding: EdgeInsets.zero, viewInsets: EdgeInsets.zero),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
