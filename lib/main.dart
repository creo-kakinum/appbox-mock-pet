import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/env.dart';
import 'data/data_source.dart';
import 'data/store.dart';
import 'ui/common.dart';
import 'ui/gate_pages.dart';
import 'ui/panel.dart';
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
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: kPri, primary: kPri, secondary: kAcc),
          scaffoldBackgroundColor: const Color(0xFFEEF3F4),
          appBarTheme: const AppBarTheme(backgroundColor: kPri, foregroundColor: Colors.white),
        ),
        builder: (context, child) => AppFrame(child: child ?? const SizedBox()),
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
      color: kPri,
      child: Column(children: [
        if (isMock)
          Container(
            color: kAcc,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                child: Row(children: [
                  const Text('モック版', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('実在の個人情報は入力しないでください',
                        style: TextStyle(color: Colors.white, fontSize: 11), overflow: TextOverflow.ellipsis),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.rate_review_outlined, color: Colors.white),
                    onPressed: () => openFeedback(context, st),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Colors.white, backgroundColor: Colors.black26, visualDensity: VisualDensity.compact),
                    onPressed: () => navKey.currentState?.push(MaterialPageRoute(builder: (_) => const ScenarioPanelPage())),
                    child: const Text('操作パネル'),
                  ),
                ]),
              ),
            ),
          ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: isMock,
            child: Stack(children: [
              RepaintBoundary(key: shotKey, child: child),
              if (n != null)
                Positioned(
                  left: 10,
                  right: 10,
                  top: 8,
                  child: GestureDetector(
                    onTap: () {
                      st.openNote(n);
                      navKey.currentState?.popUntil((r) => r.isFirst);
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
            ]),
          ),
        ),
      ]),
    );
  }
}
