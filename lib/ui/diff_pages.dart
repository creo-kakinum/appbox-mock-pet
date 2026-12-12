import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'common.dart';
import 'extra_pages.dart';
import 'more_pages.dart';
import 'tabs.dart';

/// APP-21 年間予防プラン（差別化：1年分の予防を自動で並べ、まとめて予約）
class PlanPage extends StatelessWidget {
  const PlanPage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-21 年間予防プラン';
    final st = StoreScope.of(context);
    final items = st.planItems();
    final pending = items.where((x) => !x.booked && x.date.compareTo(addDays(st.today, 120)) <= 0).take(3).toList();
    final byMonth = <String, List<({String pet, String type, String date, String clinic, bool booked})>>{};
    for (final it in items) {
      byMonth.putIfAbsent(it.date.substring(0, 7), () => []).add(it);
    }
    final pets = st.myPets;
    return Scaffold(
      appBar: AppBar(title: const Text('年間予防プラン')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('この1年の予防は ${items.length} 回', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('うち予約済み ${items.where((x) => x.booked).length} 回。次の${pending.length}回分を、予定日に近い空き枠でまとめて予約できます。',
                style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 10),
            if (pending.isNotEmpty)
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: kAcc, minimumSize: const Size.fromHeight(46)),
                onPressed: () => _bulk(context, st, pending.length),
                child: Text('次の${pending.length}回分をまとめて予約'),
              )
            else
              const Text('近い予定はすべて予約済みです', style: TextStyle(fontWeight: FontWeight.w700, color: kOk)),
          ]),
        ),
        for (final e in byMonth.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 6),
            child: Text('${int.parse(e.key.substring(0, 4))}年${int.parse(e.key.substring(5))}月', style: const TextStyle(fontWeight: FontWeight.w800, color: kPri)),
          ),
          for (final it in e.value)
            Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 6),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFD6E1E3))),
              child: ListTile(
                dense: true,
                leading: Avatar(st.petOf(it.pet)?.name ?? '?', pets.indexWhere((p) => p.id == it.pet), size: 34),
                title: Text('${st.petOf(it.pet)?.name}・${it.type}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('目安 ${jd(it.date)}'),
                trailing: it.booked ? const Pill('予約済み', bg: kOk, fg: Colors.white) : const Pill('未予約', bg: kWarn),
              ),
            ),
        ],
        if (items.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('予防の記録がまだありません'))),
      ]),
    );
  }

  Future<void> _bulk(BuildContext context, AppStore st, int n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('$n回分をまとめて予約しますか？'),
        content: const Text('予定日以降で一番近い空き枠（できるだけ10:00）に予約します。あとから個別に変更・取消できます。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('やめる')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('まとめて予約')),
        ],
      ),
    );
    if (ok != true) return;
    final done = st.bulkBook(count: n);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(done.isEmpty ? '予約できる枠がありませんでした' : '$n件中 ${done.length}件を予約しました'),
        content: Text(done.join('\n')),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );
  }
}

/// APP-22 おうちのお薬（差別化：家で飲ませる予防薬の記録と飲ませ忘れ防止）
class MedsPage extends StatelessWidget {
  const MedsPage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-22 おうちのお薬';
    final st = StoreScope.of(context);
    final ms = st.myMeds;
    return Scaffold(
      appBar: AppBar(title: const Text('おうちのお薬')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('病院で処方された予防薬を、飲ませる日にお知らせします。飲ませたら記録してください。', style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 10),
        if (ms.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('登録されたお薬はありません（処方時に病院が登録します）'))),
        for (final m in ms)
          Builder(builder: (_) {
            final due = st.medDue(m);
            final d = diffDays(st.today, due);
            final late = d < 0;
            final todayDue = d == 0;
            return Section(border: late || todayDue ? kAcc : null, children: [
              Row(children: [
                Avatar(st.petOf(m.pet)?.name ?? '?', st.myPets.indexWhere((p) => p.id == m.pet), size: 34),
                const SizedBox(width: 10),
                Expanded(child: Text('${st.petOf(m.pet)?.name}・${m.name}', style: const TextStyle(fontWeight: FontWeight.w700))),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('次に飲ませる日', style: TextStyle(fontSize: 12, color: Colors.black54)),
                    Text(jd(due), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: late || todayDue ? kAcc : kPri)),
                    Text(late ? '${-d}日すぎています' : todayDue ? '今日です' : 'あと$d日', style: TextStyle(color: late ? kBad : Colors.black54, fontSize: 13)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Text('残り', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  Text('${m.stock}回分', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: m.stock <= 1 ? kBad : Colors.black87)),
                ]),
              ]),
              const SizedBox(height: 4),
              Text('前回 ${jd(m.last)}・${m.every}日ごと', style: const TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 6, children: [
                FilledButton(onPressed: m.stock == 0 ? null : () => st.giveMed(m), child: const Text('今日飲ませた')),
                if (m.stock <= 1)
                  OutlinedButton(
                    onPressed: () {
                      st.updateDraft((x) => x
                        ..menu = '予防'
                        ..pet = m.pet
                        ..fromNotice = false);
                      Navigator.of(context).popUntil((r) => r.isFirst);
                      st.setTab(2);
                    },
                    child: const Text('処方の予約をする'),
                  ),
              ]),
            ]);
          }),
      ]),
    );
  }
}

/// APP-23 家族共有（差別化：家族にもお知らせを届ける）
class FamilyPage extends StatefulWidget {
  const FamilyPage({super.key});
  @override
  State<FamilyPage> createState() => _FamilyPageState();
}

class _FamilyPageState extends State<FamilyPage> {
  final name = TextEditingController(text: '検証 次郎（息子）');
  final email = TextEditingController(text: 'jiro.family@example.com');
  String? err;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-23 家族共有';
    final st = StoreScope.of(context);
    final o = st.me;
    if (o == null) return const Scaffold();
    return Scaffold(
      appBar: AppBar(title: const Text('家族共有')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('家族を招待すると、予防のお知らせや予約の確認が家族にも届きます。誰が病院に連れて行っても、診察券と健康手帳を見られます。', style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 12),
        Section(title: '共有している家族', children: [
          if (o.family.isEmpty) const Text('まだいません', style: TextStyle(color: Colors.black54)),
          for (final f in o.family)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Avatar(f.name, 2, size: 36),
              title: Text(f.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${f.email}\n${f.joined ? '参加中' : '招待中（参加待ち）'}'),
              isThreeLine: true,
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Switch(value: f.notify, onChanged: (_) => st.toggleFamilyNotify(f)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => st.removeFamily(f)),
              ]),
            ),
          if (o.family.isNotEmpty) const Text('スイッチ：予防と予約のお知らせを届ける', style: TextStyle(fontSize: 12, color: Colors.black54)),
        ]),
        Section(title: '家族を招待', children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: '名前', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'メールアドレス', border: OutlineInputBorder())),
          if (err != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(err!, style: const TextStyle(color: kBad))),
          const SizedBox(height: 10),
          FilledButton(onPressed: () => setState(() => err = st.addFamily(name.text, email.text)), child: const Text('招待メールを送る')),
        ]),
      ]),
    );
  }
}

/// APP-24 混雑予報（差別化：空いている時間をすすめる）
class CrowdPage extends StatefulWidget {
  const CrowdPage({super.key});
  @override
  State<CrowdPage> createState() => _CrowdPageState();
}

class _CrowdPageState extends State<CrowdPage> {
  int offset = 0;
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-24 混雑予報';
    final st = StoreScope.of(context);
    final o = st.me;
    final clinic = (o == null || o.members.isEmpty) ? 'c1' : o.members.first.clinic;
    final day = addDays(st.today, offset);
    final closed = st.isClosed(clinic, day);
    final vals = {for (final t in kTimes) t: st.crowd(clinic, day, t)};
    final best = (vals.entries.toList()..sort((a, b) => a.value.compareTo(b.value))).take(2).map((e) => e.key).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('混雑予報')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${clinics[clinic]}', style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var i = 0; i < 7; i++)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(label: Text(i == 0 ? '今日' : jd(addDays(st.today, i))), selected: offset == i, onSelected: (_) => setState(() => offset = i)),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        if (closed)
          const Notice(Text('この日は休診日です'))
        else ...[
          Notice(Text('おすすめの時間：${best.join('、')}ごろ（比較的空いています）'), color: const Color(0xFFE2F5EA)),
          for (final t in kTimes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(width: 48, child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: vals[t],
                      minHeight: 18,
                      backgroundColor: const Color(0xFFEEF3F4),
                      color: vals[t]! >= .75 ? kAcc : vals[t]! >= .5 ? const Color(0xFFE8A13C) : kOk,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(width: 44, child: Text(AppStore.crowdLabel(vals[t]!), style: const TextStyle(fontSize: 12))),
              ]),
            ),
          const SizedBox(height: 8),
          const Text('過去の来院傾向と現在の予約状況から予測しています（モックでは模擬の傾向を使用）。', style: TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: offset == 0
                ? null
                : () {
                    st.updateDraft((x) => x
                      ..clinic = clinic
                      ..date = day
                      ..time = best.first);
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    st.setTab(2);
                  },
            child: Text(offset == 0 ? '今日は「受付する」から順番を取れます' : '${jd(day)} ${best.first} で予約画面へ'),
          ),
        ],
      ]),
    );
  }
}

/// APP-25 迷子・災害カード（差別化：迷子札QRと同行避難用の情報を1枚に）
class PetCardPage extends StatefulWidget {
  const PetCardPage({super.key, required this.petId});
  final String petId;
  @override
  State<PetCardPage> createState() => _PetCardPageState();
}

class _PetCardPageState extends State<PetCardPage> {
  final feat = TextEditingController();
  final chip = TextEditingController();
  bool editing = false;
  bool loaded = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loaded) return;
    loaded = true;
    final p = StoreScope.read(context).petOf(widget.petId);
    feat.text = p?.features ?? '';
    chip.text = p?.chip ?? '';
  }

  @override
  void dispose() {
    feat.dispose();
    chip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-25 迷子・災害カード';
    final st = StoreScope.of(context);
    final p = st.petOf(widget.petId);
    final o = st.me;
    if (p == null || o == null) return const Scaffold();
    final vac = st.s.recs.where((r) => r.pet == p.id && r.type.contains('ワクチン')).toList();
    final phone = o.phone.isEmpty ? '090-****-****' : o.phone.replaceRange(4, 8, '****');
    return Scaffold(
      appBar: AppBar(title: const Text('迷子・災害カード')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kAcc, width: 3)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Pill('この子を見つけた方へ', bg: kAcc, fg: Colors.white),
              const Spacer(),
              Text(p.sp, style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Avatar(p.name, st.myPets.indexOf(p), size: 72),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  Text('${p.breed}・${ageOf(p.birth, st.today)}'),
                  const SizedBox(height: 4),
                  Text('特徴：${p.features.isEmpty ? '未登録' : p.features}', style: const TextStyle(fontSize: 13)),
                  Text('マイクロチップ：${p.chip.isEmpty ? '未登録' : p.chip}', style: const TextStyle(fontSize: 13)),
                ]),
              ),
            ]),
            const Divider(height: 24),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('飼い主への連絡', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  Text('${o.name} 様', style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('電話 $phone（QRから連絡できます）', style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 6),
                  const Text('かかりつけ', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  Text('${clinics[o.members.isEmpty ? 'c1' : o.members.first.clinic]}', style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 6),
                  const Text('ワクチン', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  Text(vac.isEmpty ? '記録なし' : vac.map((r) => '${r.type} ${r.next.compareTo(st.today) >= 0 ? '有効' : '期限切れ'}').join('\n'), style: const TextStyle(fontSize: 13)),
                ]),
              ),
              Column(children: [
                SizedBox(width: 96, height: 96, child: CustomPaint(painter: FakeQrPainter('${p.id}${o.id}'))),
                const SizedBox(height: 4),
                const Text('迷子札QR', style: TextStyle(fontSize: 11, color: Colors.black54)),
              ]),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        const Notice(Text('首輪の迷子札にQRを付けておくと、見つけた人がスマホで読み取ってすぐ連絡できます（電話番号は直接表示しません）。災害時の同行避難では、避難所でこの画面を見せてください。')),
        if (!editing)
          OutlinedButton(onPressed: () => setState(() => editing = true), child: const Text('特徴・マイクロチップ番号を編集'))
        else
          Section(children: [
            TextField(controller: feat, maxLength: 60, decoration: const InputDecoration(labelText: '毛色・特徴', border: OutlineInputBorder())),
            const SizedBox(height: 6),
            TextField(controller: chip, keyboardType: TextInputType.number, maxLength: 15, decoration: const InputDecoration(labelText: 'マイクロチップ番号（15桁）', border: OutlineInputBorder())),
            FilledButton(
                onPressed: () {
                  st.updatePetCard(p.id, feat.text, chip.text);
                  setState(() => editing = false);
                },
                child: const Text('保存')),
          ]),
        const SizedBox(height: 8),
        FilledButton.tonal(onPressed: () => showToast('迷子札用のQR画像を保存しました'), child: const Text('迷子札用のQRを保存')),
      ]),
    );
  }
}

/// 見た目だけのQR（モック）
class FakeQrPainter extends CustomPainter {
  FakeQrPainter(this.seed);
  final String seed;
  @override
  void paint(Canvas canvas, Size size) {
    const n = 21;
    final cell = size.width / n;
    final p = Paint()..color = Colors.black;
    var h = 0;
    for (final c in seed.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    bool finder(int x, int y) {
      for (final o in const [(0, 0), (14, 0), (0, 14)]) {
        final dx = x - o.$1, dy = y - o.$2;
        if (dx >= 0 && dx < 7 && dy >= 0 && dy < 7) {
          return dx == 0 || dx == 6 || dy == 0 || dy == 6 || (dx >= 2 && dx <= 4 && dy >= 2 && dy <= 4);
        }
      }
      return false;
    }

    bool inFinderArea(int x, int y) => (x < 8 && y < 8) || (x > 12 && y < 8) || (x < 8 && y > 12);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        bool on;
        if (inFinderArea(x, y)) {
          on = finder(x, y);
        } else {
          h = (h * 1103515245 + 12345) & 0x7fffffff;
          on = (h >> 16) & 1 == 1;
        }
        if (on) canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant FakeQrPainter old) => old.seed != seed;
}

/// 予約画面で使う：時間ボタンに出す混雑ラベル
String crowdShort(AppStore st, String clinic, String date, String time) => AppStore.crowdLabel(st.crowd(clinic, date, time));

/// 設定画面から家族共有を開くためのリスト項目
class FamilyTile extends StatelessWidget {
  const FamilyTile({super.key});
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final n = st.me?.family.length ?? 0;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('家族共有'),
      subtitle: Text(n == 0 ? '家族にもお知らせを届ける' : '$n人と共有中'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => push(context, const FamilyPage()),
    );
  }
}

/// ペット詳細に置くボタン
class PetExtraButtons extends StatelessWidget {
  const PetExtraButtons({super.key, required this.petId});
  final String petId;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.verified_outlined, size: 18), label: const Text('予防接種証明書'), onPressed: () => push(context, CertificatePage(petId: petId)))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.badge_outlined, size: 18), label: const Text('迷子・災害カード'), onPressed: () => push(context, PetCardPage(petId: petId)))),
        ]),
      );
}

/// ペット詳細：トリミングカルテ
class TrimButton extends StatelessWidget {
  const TrimButton({super.key, required this.petId});
  final String petId;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: OutlinedButton.icon(icon: const Icon(Icons.content_cut, size: 18), label: const Text('トリミングカルテ'), onPressed: () => push(context, TrimPage(petId: petId))),
      );
}
