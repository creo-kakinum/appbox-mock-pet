import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../core/dates.dart';
import '../data/store.dart';
import 'common.dart';

/// シナリオ操作パネル（REQ-VET-024）。モック版のみ。
/// 外部システム・病院側で起きる出来事を発生させ、本番と同じ処理を実行する。
class ScenarioPanelPage extends StatefulWidget {
  const ScenarioPanelPage({super.key});
  @override
  State<ScenarioPanelPage> createState() => _ScenarioPanelPageState();
}

class _ScenarioPanelPageState extends State<ScenarioPanelPage> {
  String sc = 'B';
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final nt = st.nextTrigger();
    final tpl = st.s.tpls.firstWhere((t) => t.id == 't2');
    final off = diffDays(realToday(), st.today);
    Widget btn(String label, VoidCallback f, {bool primary = false}) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: SizedBox(
            width: double.infinity,
            child: primary
                ? FilledButton(style: FilledButton.styleFrom(backgroundColor: kAcc), onPressed: f, child: Text(label))
                : FilledButton.tonal(onPressed: f, child: Text(label, textAlign: TextAlign.center)),
          ),
        );
    Widget h(String t) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)));
    final me = st.me;
    return Scaffold(
      appBar: AppBar(title: const Text('シナリオ操作パネル')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('モック専用の画面です。本番用のビルドには含まれません。', style: TextStyle(color: Colors.black54, fontSize: 13)),
        h('模擬日付（日付の経過）'),
        Text(jd(st.today), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: kPri)),
        Text(off == 0 ? '実際の日付と同じです' : '実際の日付より $off 日進んでいます', style: const TextStyle(color: Colors.black54, fontSize: 13)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          FilledButton(onPressed: () => st.advance(1), child: const Text('＋1日')),
          FilledButton(onPressed: () => st.advance(7), child: const Text('＋7日')),
          FilledButton(onPressed: () => st.advance(30), child: const Text('＋30日')),
          if (nt != null)
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kAcc),
              onPressed: () {
                st.advance(nt.n);
                Navigator.pop(context);
              },
              child: Text('次の通知日まで（${jd(nt.d)}）'),
            ),
        ]),
        h('アプリ'),
        btn('アプリを再起動（スプラッシュ画面から表示）', () {
          Navigator.of(context).popUntil((r) => r.isFirst);
          st.restartApp();
        }),
        h('病院側の出来事'),
        btn('受付が次の方を呼び出す（順番待ちが進む）', st.evCallNext),
        btn('受付が今日の予約を「来院」で登録（次回予定日を計算・スタンプ付与）', st.evVisit),
        btn('病院がクーポンを配信（ノミ・ダニ予防薬 10%オフ）', st.evCoupon),
        btn('病院が予防フォローを送信（予定日を過ぎた・近いのに未予約の飼い主へ）', st.evFollow),
        btn('招待した家族が参加する', st.evFamilyJoin),
        btn('受付があなたの予約日を休診にする（連絡が届く）', st.evClose),
        btn('院長がお知らせテンプレートを${tpl.approved ? '承認取消' : '承認'}（現在：${tpl.approved ? '承認済' : '承認待ち'}）', st.evApprove),
        btn('病院がお知らせ「${tpl.name}」を配信', st.evNews),
        h('外部システムの出来事'),
        btn('電話の飼い主が予約を取り消す（キャンセル待ちに通知）', st.evCancelOther),
        btn('予約サービスから予約を受信（REQ-021）', st.evExternal),
        btn('利用規約を改訂する（再同意を求める）', st.evTerms),
        btn('来店検知：ログイン中の飼い主が来院（ビーコン）', st.evBeacon),
        h('テスト用アカウント（パスワード mock1234）'),
        Text('ログイン中：${me == null ? 'なし' : '${me.name}（${me.email}）'}', style: const TextStyle(fontSize: 13)),
        const Text('demo@example.com（検証 太郎）／ sakura@example.com（仮名 さくら）', style: TextStyle(fontSize: 13, color: Colors.black54)),
        const Text('自分で会員登録したアカウントも使えます。', style: TextStyle(fontSize: 13, color: Colors.black54)),
        h('検証データの初期化（REQ-026）'),
        DropdownButton<String>(
          isExpanded: true,
          value: sc,
          items: const [
            DropdownMenuItem(value: 'A', child: Text('A：初めてアプリを使う（会員登録・同意・QR）')),
            DropdownMenuItem(value: 'B', child: Text('B：予防リマインドから予約')),
            DropdownMenuItem(value: 'C', child: Text('C：満枠とキャンセル待ち')),
          ],
          onChanged: (v) => setState(() => sc = v ?? 'B'),
        ),
        btn('このシナリオの初期データに戻す', () {
          st.reset(sc);
          Navigator.pop(context);
        }, primary: true),
        h('送信ログ（通知・外部連携）'),
        Container(
          constraints: const BoxConstraints(maxHeight: 220),
          decoration: BoxDecoration(color: const Color(0xFFEEF3F4), borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.all(8),
          child: st.s.extlog.isEmpty
              ? const Text('まだありません', style: TextStyle(color: Colors.black54))
              : ListView(shrinkWrap: true, children: [
                  for (final l in st.s.extlog.take(60)) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(l, style: const TextStyle(fontSize: 12))),
                ]),
        ),
        h('集まった指摘（${st.s.fb.length}件）'),
        for (final f in st.s.fb)
          Card(
            elevation: 0,
            color: const Color(0xFFEEF3F4),
            child: ListTile(
              leading: f.shot != null ? Image.memory(f.shot!, width: 44, fit: BoxFit.cover) : null,
              title: Text('${f.screen}｜${f.kind}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              subtitle: Text('${f.text}\n${f.at}・${f.device}', style: const TextStyle(fontSize: 12)),
            ),
          ),
        if (st.s.fb.isNotEmpty)
          OutlinedButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: st.feedbackCsv()));
              showToast('指摘をCSVでコピーしました');
            },
            child: const Text('指摘をCSVでコピー'),
          ),
        const SizedBox(height: 8),
        const Text('このモックは外部のサーバー・AI・カメラに接続せず、端末内の模擬データで動きます。', style: TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 30),
      ]),
    );
  }
}

/// フィードバック収集（REQ-VET-025）：画面ID・端末・日時を自動で付け、スクリーンショットを添付
Future<void> openFeedback(BuildContext context, AppStore st) async {
  final screen = currentScreen;
  final size = MediaQuery.sizeOf(context);
  final device = '${kIsWeb ? 'Web(PWA)' : defaultTargetPlatform.name}・${size.width.round()}×${size.height.round()}';
  Uint8List? shot;
  try {
    final b = shotKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (b != null) {
      final img = await b.toImage(pixelRatio: .6);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      shot = bd?.buffer.asUint8List();
    }
  } catch (_) {
    shot = null;
  }
  final captured = shot;
  final ctx = navKey.currentContext;
  if (ctx == null || !ctx.mounted) return;
  final text = TextEditingController();
  var kind = '不具合';
  await showDialog<void>(
    context: ctx,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: const Text('指摘・要望を送る'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('自動で付く情報\n画面ID：$screen\n端末：$device', style: const TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 8),
            if (captured != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(captured, height: 180)),
            const SizedBox(height: 8),
            DropdownButton<String>(
              isExpanded: true,
              value: kind,
              items: const [
                DropdownMenuItem(value: '不具合', child: Text('不具合')),
                DropdownMenuItem(value: '要望', child: Text('要望')),
                DropdownMenuItem(value: '質問', child: Text('質問')),
                DropdownMenuItem(value: '業務が回らない（重大）', child: Text('業務が回らない（重大）')),
              ],
              onChanged: (v) => set(() => kind = v ?? '不具合'),
            ),
            TextField(controller: text, maxLines: 4, decoration: const InputDecoration(hintText: '例：予防の種類が多くて選びにくい', border: OutlineInputBorder())),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('やめる')),
          FilledButton(
            onPressed: () {
              if (text.text.trim().isEmpty) {
                showToast('内容を入力してください');
                return;
              }
              st.addFeedback(screen: screen, device: device, kind: kind, text: text.text.trim(), shot: captured);
              Navigator.pop(c);
            },
            child: const Text('送信'),
          ),
        ],
      ),
    ),
  );
  text.dispose();
}
