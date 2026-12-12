import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'common.dart';
import 'extra_pages.dart';
import 'tabs.dart';

// 利用者の声から取り入れた機能：遅れのお知らせ／アプリ会計／病院とのメッセージ／料金の目安／文字の大きさ／待つ場所

/// 通知に「開く画面」がある場合はその画面を開く
void openNoteTarget(BuildContext context, AppStore st, Note n) {
  st.openNote(n);
  final page = switch (n.go) {
    'bills' => const BillsPage(),
    'msg' => const MsgPage(),
    'checkin' => const CheckinPage(),
    _ => null,
  };
  if (page != null) navKey.currentState?.push(MaterialPageRoute(builder: (_) => page));
}

/// 本日の診察の遅れ（予約・受付している飼い主にだけ表示）
class DelayCard extends StatelessWidget {
  const DelayCard({super.key});
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final d = st.myDelay();
    if (d == 0) return const SizedBox.shrink();
    final r = st.myTodayRes;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFFFF6E6), borderRadius: BorderRadius.circular(18), boxShadow: kShadow),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: const Color(0xFFFDE7C2), borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.schedule, color: Color(0xFFB26B00)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('本日の診察は約$d分遅れています', style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('${r == null ? '' : 'ご予約 ${r.time} → ${addMin(r.time, d)} ごろのご案内の見込み。'}ご来院の時間の目安にしてください。',
                style: const TextStyle(color: kMute, fontSize: 13)),
          ]),
        ),
      ]),
    );
  }
}

/// 未払いのお会計（ホーム）
class UnpaidBillCard extends StatelessWidget {
  const UnpaidBillCard({super.key});
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final b = st.unpaidBill;
    if (b == null) return const SizedBox.shrink();
    return Section(children: [
      InkWell(
        onTap: () => push(context, BillPage(billId: b.id)),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.currency_yen, color: kPri),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('お会計 ${yen(b.total)} のお支払い', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const Text('アプリで払うと会計待ちなしで帰れます', style: TextStyle(color: kMute, fontSize: 12)),
            ]),
          ),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kAcc, minimumSize: const Size(0, 36)),
              onPressed: () => push(context, BillPage(billId: b.id)),
              child: const Text('支払う')),
        ]),
      ),
    ]);
  }
}

/// APP-24 お会計・明細
class BillsPage extends StatelessWidget {
  const BillsPage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-24 お会計・明細';
    final st = StoreScope.of(context);
    final bs = st.myBills;
    return Scaffold(
      appBar: AppBar(title: const Text('お会計・明細')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (!bs.any((b) => b.status == '未払い')) const Notice(Text('未払いのお会計はありません'), color: const Color(0xFFE2F4EA)),
        for (final b in bs)
          Section(children: [
            InkWell(
              onTap: () => push(context, BillPage(billId: b.id)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Pill(b.status == '未払い' ? 'お支払い待ち' : b.status == '窓口' ? '窓口で支払い' : '支払い済み',
                      bg: b.status == '未払い' ? kAcc : kOk, fg: Colors.white),
                  const Spacer(),
                  Text(jd(b.date), style: const TextStyle(color: kMute)),
                ]),
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(st.petOf(b.pet)?.name ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(b.items.map((x) => x.$1).join('・'), style: const TextStyle(color: kMute, fontSize: 12)),
                    ]),
                  ),
                  Text(yen(b.total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                ]),
              ]),
            ),
          ]),
        if (bs.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('まだ明細はありません'))),
        const Text('来院後、病院で会計の準備ができるとここに届きます。アプリで支払うと会計を待たずに帰れます（このモックでは実際のお支払いは発生しません）。',
            style: TextStyle(color: kMute, fontSize: 12)),
      ]),
    );
  }
}

class BillPage extends StatelessWidget {
  const BillPage({super.key, required this.billId});
  final String billId;
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final b = st.s.bills.where((x) => x.id == billId).firstOrNull;
    if (b == null) return const BillsPage();
    currentScreen = 'APP-25 お支払い・領収書';
    return Scaffold(
      appBar: AppBar(title: Text(b.status == '未払い' ? 'お支払い' : '明細・領収書')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Section(children: [
          Row(children: [
            Expanded(child: Text(clinics[b.clinic]!, style: const TextStyle(fontWeight: FontWeight.w800))),
            Text(jd(b.date), style: const TextStyle(color: kMute)),
          ]),
          Text('${st.petOf(b.pet)?.name ?? ''} 様・伝票番号 ${b.no}', style: const TextStyle(color: kMute, fontSize: 12)),
          const SizedBox(height: 8),
          for (final x in b.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [Expanded(child: Text(x.$1)), Text(yen(x.$2), style: const TextStyle(fontWeight: FontWeight.w700))]),
            ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(children: [
              const Expanded(child: Text('合計（税込）', style: TextStyle(fontWeight: FontWeight.w800))),
              Text(yen(b.total), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kPri)),
            ]),
          ),
        ]),
        if (b.status == '未払い')
          Section(title: 'お支払い方法', children: [
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.credit_card),
              title: Text('登録済みのお支払い方法（モック）'),
              subtitle: Text('このモックでは実際の決済は行いません'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kAcc, minimumSize: const Size.fromHeight(48)),
              onPressed: () => st.payBill(b),
              child: Text('${yen(b.total)} をアプリで支払う'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), onPressed: () => st.payDesk(b), child: const Text('窓口で支払う')),
          ])
        else ...[
          Notice(
              Text(b.status == '窓口' ? '窓口でのお支払いを選びました。受付でお名前をお伝えください。' : '${b.paidAt} にアプリでお支払い済みです。会計を待たずにお帰りいただけます。'),
              color: const Color(0xFFE2F4EA)),
          if (b.status == '支払済')
            OutlinedButton.icon(
              onPressed: () => showToast('領収書を保存しました（PDF・模擬）'),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('領収書を保存（PDF・模擬）'),
            ),
        ],
        const SizedBox(height: 8),
        TextButton(onPressed: () => push(context, const MsgPage()), child: const Text('金額や内容の疑問は、病院にメッセージで確認できます')),
      ]),
    );
  }
}

/// APP-26 病院とメッセージ
class MsgPage extends StatefulWidget {
  const MsgPage({super.key});
  @override
  State<MsgPage> createState() => _MsgPageState();
}

class _MsgPageState extends State<MsgPage> {
  final ctl = TextEditingController();
  final sc = ScrollController();
  String? photo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      StoreScope.read(context).readMsgs();
      _toEnd();
    });
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (sc.hasClients) sc.jumpTo(sc.position.maxScrollExtent);
      });

  @override
  void dispose() {
    ctl.dispose();
    sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-26 病院とメッセージ';
    final st = StoreScope.of(context);
    final o = st.me;
    final cl = o?.members.firstOrNull?.clinic;
    final ms = st.myMsgs;
    return Scaffold(
      appBar: AppBar(title: const Text('病院とメッセージ')),
      body: cl == null
          ? const Center(child: Text('病院の会員登録をすると、病院とメッセージをやりとりできます'))
          : Column(children: [
              Expanded(
                child: ListView(controller: sc, padding: const EdgeInsets.all(16), children: [
                  Notice(Text('${clinics[cl]}の受付に届きます。返信は診療時間内（$kHours）です。急な症状や緊急のときは、お電話でご連絡ください。')),
                  if (ms.isEmpty)
                    const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('お薬の飲ませ方、術後の様子、料金のことなど、気になることを病院に送れます。写真も添付できます。', textAlign: TextAlign.center, style: TextStyle(color: kMute))),
                  for (final m in ms) _Bubble(m: m, pet: m.photo == null ? null : st.petOf(m.photo!)),
                ]),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: kLine))),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    if (photo != null)
                      Row(children: [
                        Chip(
                            avatar: const Icon(Icons.image_outlined, size: 18),
                            label: Text('写真を添付：${st.petOf(photo!)?.name ?? ''}（模擬）'),
                            onDeleted: () => setState(() => photo = null)),
                      ]),
                    Row(children: [
                      IconButton(
                        tooltip: '写真を添付（模擬）',
                        onPressed: () => setState(() => photo = st.myPets.firstOrNull?.id),
                        icon: const Icon(Icons.add_photo_alternate_outlined, color: kPri),
                      ),
                      Expanded(child: TextField(controller: ctl, decoration: const InputDecoration(hintText: 'メッセージを入力', isDense: true))),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          final e = st.sendMsg(ctl.text, photo: photo);
                          if (e != null) {
                            showToast(e);
                            return;
                          }
                          ctl.clear();
                          setState(() => photo = null);
                          _toEnd();
                        },
                        child: const Text('送信'),
                      ),
                    ]),
                  ]),
                ),
              ),
            ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.m, this.pet});
  final Msg m;
  final Pet? pet;
  @override
  Widget build(BuildContext context) {
    final me = m.from == 'owner';
    final fg = me ? Colors.white : kInk;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: me ? kPri : Colors.white,
          boxShadow: kShadow,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(me ? 16 : 4),
            bottomRight: Radius.circular(me ? 4 : 16),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!me) Text('${clinics[m.clinic]}${m.by.isEmpty ? '' : '・${m.by}'}', style: const TextStyle(color: kMute, fontSize: 11)),
          if (pet != null)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .15), borderRadius: BorderRadius.circular(12)),
              child: Column(children: [
                PetAvatar(pet, size: 110),
                Text('写真（模擬）', style: TextStyle(color: fg, fontSize: 11)),
              ]),
            ),
          if (m.text.isNotEmpty) Text(m.text, style: TextStyle(color: fg, height: 1.5)),
          Align(
            alignment: Alignment.centerRight,
            child: Text('${m.at.substring(5).replaceFirst('-', '/')}${me ? (m.answered ? ' 既読' : ' 送信済み') : ''}',
                style: TextStyle(color: me ? Colors.white70 : kMute, fontSize: 11)),
          ),
        ]),
      ),
    );
  }
}

/// APP-27 料金の目安
class PricePage extends StatelessWidget {
  const PricePage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-27 料金の目安';
    return Scaffold(
      appBar: AppBar(title: const Text('料金の目安')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Section(children: [
          for (final e in kPrice.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.key, style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (kPriceNote[e.key] != null) Text(kPriceNote[e.key]!, style: const TextStyle(color: kMute, fontSize: 12)),
                  ]),
                ),
                Text('${yen(e.value)}〜', style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
            ),
        ]),
        const Text('税込・モックの金額です。検査やお薬の内容、体重によって変わります。診察の前に費用が気になるときは、受付またはメッセージでお尋ねください。',
            style: TextStyle(color: kMute, fontSize: 12)),
      ]),
    );
  }
}

/// 予約画面などに出す料金の目安の1行
class PriceLine extends StatelessWidget {
  const PriceLine({super.key, required this.menu, this.detail});
  final String menu;
  final String? detail;
  @override
  Widget build(BuildContext context) {
    final note = menu != '予防' ? '検査・お薬は別途' : kPriceNote[detail];
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        const Icon(Icons.currency_yen, size: 18, color: kPri),
        const SizedBox(width: 6),
        Expanded(child: Text('料金の目安 ${yen(priceOf(menu, detail))}〜${note == null ? '' : '（$note）'}', style: const TextStyle(fontSize: 13))),
        TextButton(onPressed: () => push(context, const PricePage()), child: const Text('料金表')),
      ]),
    );
  }
}

/// 設定：文字の大きさ
class FontSizeTile extends StatelessWidget {
  const FontSizeTile({super.key});
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final v = st.s.fontScale;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('文字の大きさ'),
      subtitle: const Text('この端末の表示だけ変わります'),
      trailing: SegmentedButton<double>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: 1.0, label: Text('標準')),
          ButtonSegment(value: 1.15, label: Text('大')),
          ButtonSegment(value: 1.3, label: Text('特大')),
        ],
        selected: {v == 1.15 || v == 1.3 ? v : 1.0},
        onSelectionChanged: (x) => st.setFontScale(x.first),
      ),
    );
  }
}
