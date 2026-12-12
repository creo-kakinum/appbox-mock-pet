import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'common.dart';
import 'voice_pages.dart';
import 'diff_pages.dart';
import 'more_pages.dart';
import 'sub_pages.dart';
import 'tabs.dart';

/// APP-16 受付・順番待ち
class CheckinPage extends StatefulWidget {
  const CheckinPage({super.key});
  @override
  State<CheckinPage> createState() => _CheckinPageState();
}

class _CheckinPageState extends State<CheckinPage> {
  String? pet;
  String menu = '診療';
  String place = '待合室';
  String? err;

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-16 受付・順番待ち';
    final st = StoreScope.of(context);
    final o = st.me;
    if (o == null) return const Scaffold();
    final c = st.myCheckin;
    final todays = st.myUpcomingRes().where((r) => r.date == st.today).toList();
    final Reservation? todayRes = todays.isEmpty ? null : todays.first;
    return Scaffold(
      appBar: AppBar(title: const Text('受付・順番待ち')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (c != null) ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(colors: c.status == '診察中' ? [kAcc, const Color(0xFFC94A2A)] : [kPri, const Color(0xFF0F4B57)]),
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.white),
              child: Column(children: [
                Text(clinics[c.clinic]!, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 6),
                const Text('受付番号', style: TextStyle(color: Colors.white70)),
                Text('${c.no}', style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w800, height: 1.1)),
                const SizedBox(height: 6),
                if (c.status == '診察中')
                  const Text('順番になりました。診察室へお入りください', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))
                else ...[
                  Text(st.aheadOf(c) == 0 ? '次にお呼びします' : 'あと ${st.aheadOf(c)} 人', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  Text('待ち時間の目安 約${st.waitMinutes(c)}分', style: const TextStyle(color: Colors.white70)),
                ],
                const SizedBox(height: 4),
                Text('${st.petOf(c.pet)?.name ?? ''}・${c.menu}・${c.place}', style: const TextStyle(color: Colors.white70)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          const DelayCard(),
          Notice(Text(c.place == '車・院外'
              ? '車・院外でお待ちください。順番が近づいたら通知でお知らせします。'
              : c.place == '猫用の静かなエリア'
                  ? '猫用の静かなエリアでお待ちください。犬と離れた場所をご用意しています。'
                  : '順番が近づいたら通知でお知らせします。院外（駐車場など）でお待ちいただいても大丈夫です。')),
          if (c.status == '待ち')
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: kBad, side: const BorderSide(color: kBad)),
              onPressed: st.cancelCheckin,
              child: const Text('受付を取り消す'),
            ),
        ] else if (o.members.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('病院の会員登録をすると受付できます')))
        else ...[
          Section(title: '本日の受付', children: [
            Text('${clinics[o.members.first.clinic]}　いま待っている方：${st.s.checkins.where((x) => x.clinic == o.members.first.clinic && x.date == st.today && x.status == '待ち').length}人',
                style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 8),
            if (todayRes != null)
              Notice(Text('本日 ${todayRes.time} のご予約（${todayRes.menu}${todayRes.detail.isEmpty ? '' : '・${todayRes.detail}'}）があります。来院したら受付してください。'))
            else ...[
              const Text('ペット', style: TextStyle(fontWeight: FontWeight.w700)),
              Wrap(spacing: 8, children: [
                for (final p in st.myPets) ChoiceChip(label: Text(p.name), selected: (pet ?? st.myPets.first.id) == p.id, onSelected: (_) => setState(() => pet = p.id)),
              ]),
              const SizedBox(height: 8),
              const Text('ご用件', style: TextStyle(fontWeight: FontWeight.w700)),
              Wrap(spacing: 8, children: [
                for (final m in kMenus) ChoiceChip(label: Text(m), selected: menu == m, onSelected: (_) => setState(() => menu = m)),
              ]),
            ],
            const SizedBox(height: 8),
            const Text('待つ場所', style: TextStyle(fontWeight: FontWeight.w700)),
            Builder(builder: (_) {
              final cat = st.petOf(todayRes?.pet ?? pet ?? st.myPets.firstOrNull?.id ?? '')?.sp == '猫';
              final opts = kPlaces.where((x) => cat || x != '猫用の静かなエリア').toList();
              final cur = opts.contains(place) ? place : '待合室';
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, children: [
                  for (final x in opts)
                    ChoiceChip(label: Text(x == '猫用の静かなエリア' ? '猫用エリア' : x), selected: cur == x, onSelected: (_) => setState(() => place = x)),
                ]),
                Text(
                    cur == '車・院外'
                        ? '車や院外で待てます。順番が近づいたら通知します。'
                        : cur == '猫用の静かなエリア'
                            ? '犬と離れた静かな場所でお待ちいただけます。'
                            : '待合室でお待ちください。',
                    style: const TextStyle(color: kMute, fontSize: 12)),
              ]);
            }),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: kBad))),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kAcc, minimumSize: const Size.fromHeight(48)),
              onPressed: st.myPets.isEmpty
                  ? null
                  : () => setState(() => err = st.checkIn(
                        clinic: todayRes?.clinic ?? o.members.first.clinic,
                        pet: todayRes?.pet ?? pet ?? st.myPets.first.id,
                        menu: todayRes?.menu ?? menu,
                        place: place,
                      )),
              child: const Text('受付する'),
            ),
          ]),
          const DelayCard(),
          const Text('院内の受付機に並ばず、アプリで順番を取れます。', style: TextStyle(color: Colors.black54, fontSize: 13)),
        ],
      ]),
    );
  }
}

/// APP-17 Web問診票（予約に紐づけて来院前に入力）
class QuestionnairePage extends StatefulWidget {
  const QuestionnairePage({super.key, required this.resId});
  final String resId;
  @override
  State<QuestionnairePage> createState() => _QuestionnairePageState();
}

class _QuestionnairePageState extends State<QuestionnairePage> {
  String condition = 'いつも通り';
  String appetite = 'いつも通り';
  final Set<String> symptoms = {};
  final note = TextEditingController();
  bool loaded = false;
  static const symptomList = ['嘔吐', '下痢', '咳', 'かゆみ', '元気がない', '特になし'];

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-17 Web問診票';
    final st = StoreScope.of(context);
    final r = st.s.res.firstWhere((x) => x.id == widget.resId);
    if (!loaded) {
      loaded = true;
      condition = r.q['condition'] ?? condition;
      appetite = r.q['appetite'] ?? appetite;
      final sy = r.q['symptoms'];
      if (sy != null && sy.isNotEmpty) symptoms.addAll(sy.split('、'));
      note.text = r.q['note'] ?? '';
    }
    Widget seg(String label, String value, List<String> opts, void Function(String) on) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 12),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Wrap(spacing: 8, children: [for (final o in opts) ChoiceChip(label: Text(o), selected: value == o, onSelected: (_) => setState(() => on(o)))]),
        ]);
    return Scaffold(
      appBar: AppBar(title: const Text('Web問診票')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Section(children: [
          Text('${jd(r.date)} ${r.time}　${r.menu}${r.detail.isEmpty ? '' : '（${r.detail}）'}', style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('${clinics[r.clinic]}・${st.petOf(r.pet)?.name ?? ''}', style: const TextStyle(color: Colors.black54)),
          if (r.q['done'] == '1') const Padding(padding: EdgeInsets.only(top: 6), child: Pill('送信済み（変更できます）', bg: kOk, fg: Colors.white)),
        ]),
        seg('最近の様子', condition, const ['いつも通り', '少し元気がない', '元気がない'], (v) => condition = v),
        seg('食欲', appetite, const ['いつも通り', '少ない', '食べない'], (v) => appetite = v),
        const SizedBox(height: 12),
        const Text('気になること（複数選択）', style: TextStyle(fontWeight: FontWeight.w700)),
        Wrap(spacing: 8, children: [
          for (final x in symptomList)
            FilterChip(
              label: Text(x),
              selected: symptoms.contains(x),
              onSelected: (v) => setState(() {
                if (x == '特になし') symptoms.clear();
                if (x != '特になし') symptoms.remove('特になし');
                v ? symptoms.add(x) : symptoms.remove(x);
              }),
            ),
        ]),
        const SizedBox(height: 12),
        TextField(controller: note, maxLines: 4, maxLength: 300, decoration: const InputDecoration(labelText: '獣医師に伝えたいこと（任意）', border: OutlineInputBorder())),
        if (st.diarySummary(r.pet).isNotEmpty)
          Notice(Text('体調日記から自動で添付します（直近7日）\n${st.diarySummary(r.pet)}', style: const TextStyle(fontSize: 13)), color: kSoft),
        const Text('入力内容は受付と獣医師だけが見ます。急ぎの症状はお電話ください。', style: TextStyle(color: Colors.black54, fontSize: 13)),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () {
            st.saveQuestionnaire(r.id, {'condition': condition, 'appetite': appetite, 'symptoms': symptoms.join('、'), 'note': note.text.trim(), 'diary': st.diarySummary(r.pet)});
            Navigator.pop(context);
          },
          child: const Text('送信する'),
        ),
      ]),
    );
  }
}

/// APP-18 スタンプカード・クーポン
class CouponPage extends StatelessWidget {
  const CouponPage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-18 クーポン';
    final st = StoreScope.of(context);
    final o = st.me;
    if (o == null) return const Scaffold();
    final cs = st.myCoupons;
    return Scaffold(
      appBar: AppBar(title: const Text('スタンプ・クーポン')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Section(title: 'スタンプカード', children: [
          Text('来院ごとに1つ。${kStampGoal}個でクーポンをお届けします。', style: const TextStyle(color: Colors.black54, fontSize: 13)),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            for (var i = 0; i < kStampGoal; i++)
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < o.stamps ? kAcc : Colors.white,
                  border: Border.all(color: i < o.stamps ? kAcc : const Color(0xFFD6E1E3), width: 2),
                ),
                child: Icon(Icons.pets, color: i < o.stamps ? Colors.white : const Color(0xFFD6E1E3)),
              ),
          ]),
          const SizedBox(height: 8),
          Center(child: Text('あと ${kStampGoal - o.stamps} 個', style: const TextStyle(fontWeight: FontWeight.w800, color: kAcc))),
        ]),
        const Text('クーポン', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        if (cs.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('クーポンはまだありません'))),
        for (final c in cs)
          Opacity(
            opacity: c.used || c.until.compareTo(st.today) < 0 ? .5 : 1,
            child: Section(border: c.used ? null : kAcc, children: [
              Row(children: [
                Pill(c.from == 'スタンプ' ? 'スタンプ特典' : c.from == '誕生日' ? 'お誕生日' : '病院から', bg: kSoft),
                const Spacer(),
                Text('${jd(c.until)}まで', style: const TextStyle(color: Colors.black54, fontSize: 13)),
              ]),
              const SizedBox(height: 6),
              Text(c.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(c.desc, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 8),
              if (c.used)
                const Text('使用済み', style: TextStyle(fontWeight: FontWeight.w700))
              else if (c.until.compareTo(st.today) < 0)
                const Text('有効期限切れ', style: TextStyle(fontWeight: FontWeight.w700))
              else
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kAcc),
                  onPressed: () => _use(context, st, c),
                  child: const Text('受付で使う'),
                ),
            ]),
          ),
      ]),
    );
  }

  Future<void> _use(BuildContext context, AppStore st, Coupon c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(c.title),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('受付スタッフにこの画面を見せてください。'),
          const SizedBox(height: 12),
          SizedBox(height: 56, width: 240, child: CustomPaint(painter: BarcodePainter(c.id.replaceAll(RegExp(r'\D'), '').padLeft(8, '0').substring(0, 8)))),
          const SizedBox(height: 8),
          const Text('スタッフが確認したら「使用済みにする」を押します。', style: TextStyle(fontSize: 12, color: Colors.black54)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('閉じる')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('使用済みにする')),
        ],
      ),
    );
    if (ok == true) st.useCoupon(c);
  }
}

/// APP-19 病院の情報
class ClinicInfoPage extends StatelessWidget {
  const ClinicInfoPage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-19 病院の情報';
    final st = StoreScope.of(context);
    final o = st.me;
    final cs = (o?.members ?? []).map((m) => m.clinic).toList();
    final list = cs.isEmpty ? clinics.keys.toList() : cs;
    return Scaffold(
      appBar: AppBar(title: const Text('病院の情報')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final c in list)
          Section(title: clinics[c], children: [
            ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(height: 130, width: double.infinity, child: CustomPaint(painter: _MapPainter()))),
            const SizedBox(height: 10),
            _row(Icons.place_outlined, clinicAddr[c]!),
            _row(Icons.schedule, kHours),
            _row(Icons.event_busy_outlined, '定休日：${(st.s.closedWd[c] ?? const <int>[]).map((i) => weekdayJa[i - 1]).join('・')}曜日'),
            _row(Icons.phone_outlined, clinicTels[c]!),
            Builder(builder: (_) {
              final hs = (st.s.closed[c] ?? const <String>[]).where((d) => d.compareTo(st.today) >= 0).toList();
              return _row(Icons.info_outline, '臨時休診：${hs.isEmpty ? '予定なし' : hs.map(jd).join('、')}');
            }),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              FilledButton.tonal(onPressed: () => showToast('電話アプリを開きます（${clinicTels[c]}）'), child: const Text('電話する')),
              OutlinedButton(onPressed: () => showToast('地図アプリを開きます'), child: const Text('地図アプリで開く')),
              OutlinedButton(onPressed: () => push(context, const PricePage()), child: const Text('料金の目安')),
              OutlinedButton(onPressed: () => push(context, const MsgPage()), child: const Text('メッセージ')),
            ]),
          ]),
        const Text('夜間・休日の急な症状は、夜間救急動物病院へご連絡ください（模擬：0120-000-000）。', style: TextStyle(color: Colors.black54, fontSize: 13)),
      ]),
    );
  }

  Widget _row(IconData i, String t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(i, size: 18, color: kPri), const SizedBox(width: 8), Expanded(child: Text(t))]),
      );
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE8EFE9));
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 10;
    canvas.drawLine(Offset(0, size.height * .62), Offset(size.width, size.height * .48), road);
    canvas.drawLine(Offset(size.width * .38, 0), Offset(size.width * .46, size.height), road);
    final block = Paint()..color = const Color(0xFFD9E4DC);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(size.width * .55, size.height * .1, size.width * .3, size.height * .25), const Radius.circular(6)), block);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(size.width * .06, size.height * .7, size.width * .25, size.height * .2), const Radius.circular(6)), block);
    final c = Offset(size.width * .5, size.height * .5);
    canvas.drawCircle(c.translate(0, 4), 12, Paint()..color = Colors.black26);
    canvas.drawCircle(c, 12, Paint()..color = kAcc);
    canvas.drawCircle(c, 5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// APP-20 予防接種証明書
class CertificatePage extends StatelessWidget {
  const CertificatePage({super.key, required this.petId});
  final String petId;
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-20 予防接種証明書';
    final st = StoreScope.of(context);
    final p = st.petOf(petId);
    if (p == null) return const Scaffold();
    final rs = st.s.recs.where((r) => r.pet == p.id && r.type.contains('ワクチン')).toList()..sort((a, b) => b.date.compareTo(a.date));
    final valid = rs.isNotEmpty && rs.every((r) => r.next.compareTo(st.today) >= 0);
    return Scaffold(
      appBar: AppBar(title: const Text('予防接種証明書')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kPri, width: 2)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Center(child: Text('予防接種証明書', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 2))),
            const SizedBox(height: 12),
            Text('ペット：${p.name}（${p.sp}・${p.breed}）', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('生年月日：${p.birth.replaceAll('-', '/')}'),
            Text('飼い主：${st.me?.name ?? ''} 様'),
            const Divider(height: 24),
            if (rs.isEmpty) const Text('ワクチンの記録がありません'),
            for (final r in rs)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(child: Text(r.type, style: const TextStyle(fontWeight: FontWeight.w700))),
                  Text('接種 ${r.date.replaceAll('-', '/')}\n有効 ${r.next.replaceAll('-', '/')}まで', textAlign: TextAlign.right, style: const TextStyle(fontSize: 13)),
                ]),
              ),
            const Divider(height: 24),
            Row(children: [
              Expanded(child: Text('${clinics[rs.isEmpty ? 'c1' : rs.first.clinic]}\n獣医師 桜井（模擬）\n表示日 ${st.today.replaceAll('-', '/')}', style: const TextStyle(fontSize: 13))),
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: kBad, width: 2)),
                child: const Text('さくら\n動物病院', textAlign: TextAlign.center, style: TextStyle(color: kBad, fontSize: 11, fontWeight: FontWeight.w800)),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        Notice(Text(valid ? 'すべてのワクチンが有効期間内です。ドッグランやトリミングサロンでこの画面を見せてください。' : '有効期間が切れているワクチンがあります。予約画面から接種の予約ができます。'),
            color: valid ? const Color(0xFFE2F5EA) : kWarn),
      ]),
    );
  }
}

/// ペット詳細の体重グラフと記録
class WeightSection extends StatelessWidget {
  const WeightSection({super.key, required this.petId});
  final String petId;
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final ws = st.weightsOf(petId);
    return Section(title: '体重の記録', children: [
      if (ws.isEmpty)
        const Text('まだ記録がありません', style: TextStyle(color: Colors.black54))
      else ...[
        Row(children: [
          Text('${ws.last.kg.toStringAsFixed(1)} kg', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kPri)),
          const SizedBox(width: 8),
          if (ws.length > 1)
            Builder(builder: (_) {
              final d = ws.last.kg - ws[ws.length - 2].kg;
              return Text('前回から ${d >= 0 ? '+' : ''}${d.toStringAsFixed(1)} kg', style: TextStyle(color: d.abs() >= .3 ? kAcc : Colors.black54));
            }),
        ]),
        const SizedBox(height: 8),
        SizedBox(height: 140, width: double.infinity, child: CustomPaint(painter: _WeightPainter(ws))),
        const SizedBox(height: 4),
        Text('${jd(ws.first.date)} 〜 ${jd(ws.last.date)}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
      ],
      const SizedBox(height: 8),
      FilledButton.tonal(onPressed: () => _add(context, st), child: const Text('＋ 体重を記録')),
    ]);
  }

  Future<void> _add(BuildContext context, AppStore st) async {
    final kg = TextEditingController();
    String? err;
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('体重を記録'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('日付：${jd(st.today)}'),
            const SizedBox(height: 8),
            TextField(controller: kg, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: '体重（kg）', hintText: '例：3.8', border: OutlineInputBorder())),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(err!, style: const TextStyle(color: kBad))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('やめる')),
            FilledButton(
              onPressed: () {
                final e = st.addWeight(petId, st.today, kg.text);
                if (e != null) {
                  set(() => err = e);
                  return;
                }
                Navigator.pop(c);
                showToast('体重を記録しました');
              },
              child: const Text('記録する'),
            ),
          ],
        ),
      ),
    );
    kg.dispose();
  }
}

class _WeightPainter extends CustomPainter {
  _WeightPainter(this.ws);
  final List<Weight> ws;
  @override
  void paint(Canvas canvas, Size size) {
    final vals = ws.map((w) => w.kg).toList();
    var lo = vals.reduce((a, b) => a < b ? a : b);
    var hi = vals.reduce((a, b) => a > b ? a : b);
    if (hi - lo < .5) {
      lo -= .25;
      hi += .25;
    }
    const padL = 36.0, padR = 10.0, padT = 10.0, padB = 10.0;
    final w = size.width - padL - padR, h = size.height - padT - padB;
    final grid = Paint()
      ..color = const Color(0xFFE3EBED)
      ..strokeWidth = 1;
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (var i = 0; i <= 2; i++) {
      final y = padT + h * i / 2;
      canvas.drawLine(Offset(padL, y), Offset(size.width - padR, y), grid);
      final v = hi - (hi - lo) * i / 2;
      tp.text = TextSpan(text: v.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.black54));
      tp.layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }
    Offset pt(int i) => Offset(padL + (vals.length == 1 ? w / 2 : w * i / (vals.length - 1)), padT + h * (hi - vals[i]) / (hi - lo));
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < vals.length; i++) {
      path.lineTo(pt(i).dx, pt(i).dy);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = kPri
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
    for (var i = 0; i < vals.length; i++) {
      canvas.drawCircle(pt(i), i == vals.length - 1 ? 5 : 3.5, Paint()..color = i == vals.length - 1 ? kAcc : kPri);
    }
  }

  @override
  bool shouldRepaint(covariant _WeightPainter old) => old.ws.length != ws.length || (ws.isNotEmpty && old.ws.last.id != ws.last.id);
}

/// ホームのメニュー
class HomeMenu extends StatelessWidget {
  const HomeMenu({super.key});
  static const _t = {
    'teal': (Color(0xFFE3F2F4), Color(0xFF0B6E7F)),
    'coral': (Color(0xFFFDEAE4), Color(0xFFE0573A)),
    'amber': (Color(0xFFFDF1DC), Color(0xFFC07D12)),
    'green': (Color(0xFFE2F4EA), Color(0xFF1D7F4E)),
    'violet': (Color(0xFFEFEAFD), Color(0xFF6A4FD0)),
    'blue': (Color(0xFFE4EFFD), Color(0xFF2C6FD1)),
    'pink': (Color(0xFFFDE8F0), Color(0xFFC43D78)),
    'gray': (Color(0xFFEEF1F3), Color(0xFF55656B)),
  };
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final ck = st.myCheckin;
    final coupons = st.myCoupons.where((c) => !c.used && c.until.compareTo(st.today) >= 0).length;
    final meds = st.myMeds.where((m) => st.medDue(m).compareTo(st.today) <= 0).length;
    Widget item(IconData i, String l, Widget page, String tint, {String? badge}) {
      final (bg, fg) = _t[tint]!;
      return InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => push(context, page),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Badge(
              isLabelVisible: badge != null,
              label: Text(badge ?? ''),
              backgroundColor: kAcc,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(15)),
                child: Icon(i, color: fg, size: 24),
              ),
            ),
            const SizedBox(height: 6),
            Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kInk)),
          ]),
        ),
      );
    }

    Widget group(String title, List<Widget> items) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SecHead(title),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: kShadow),
            child: Column(children: [
              for (var i = 0; i < items.length; i += 4)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
                  child: Row(children: [
                    for (var k = i; k < i + 4; k++) Expanded(child: k < items.length ? items[k] : const SizedBox()),
                  ]),
                ),
            ]),
          ),
        ]);
    final um = st.unreadMsgs;
    final ub = st.myBills.where((b) => b.status == '未払い').length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(children: [
        group('よく使う', [
          item(Icons.how_to_reg_outlined, ck == null ? '受付する' : '受付 ${ck.no}番', const CheckinPage(), 'coral',
              badge: ck == null ? null : (ck.status == '診察中' ? '!' : '${st.aheadOf(ck)}')),
          item(Icons.badge_outlined, '診察券', const CardPage(), 'teal'),
          item(Icons.event_note_outlined, '予約一覧', const MyResPage(), 'blue'),
          item(Icons.chat_bubble_outline, 'メッセージ', const MsgPage(), 'violet', badge: um == 0 ? null : '$um'),
          item(Icons.currency_yen, 'お会計', const BillsPage(), 'green', badge: ub == 0 ? null : '$ub'),
          item(Icons.local_offer_outlined, 'クーポン', const CouponPage(), 'pink', badge: coupons == 0 ? null : '$coupons'),
          item(Icons.local_hospital_outlined, '病院の情報', const ClinicInfoPage(), 'blue'),
          item(Icons.query_stats, '混雑予報', const CrowdPage(), 'violet'),
        ]),
        group('健康管理', [
          item(Icons.edit_calendar_outlined, '体調日記', const DiaryPage(), 'green'),
          item(Icons.event_repeat, '予防プラン', const PlanPage(), 'teal'),
          item(Icons.medication_outlined, 'おうちのお薬', const MedsPage(), 'amber', badge: meds == 0 ? null : '$meds'),
          item(Icons.contact_emergency_outlined, '迷子カード', PetCardPage(petId: st.myPets.isEmpty ? '' : st.myPets.first.id), 'coral'),
        ]),
        group('その他', [
          item(Icons.payments_outlined, '料金の目安', const PricePage(), 'amber'),
          item(Icons.family_restroom, '家族共有', const FamilyPage(), 'pink'),
          item(Icons.qr_code_scanner, '病院を追加', const QrPage(), 'gray'),
          item(Icons.text_fields, '文字の大きさ', const SettingsPage(), 'teal'),
        ]),
      ]),
    );
  }
}

