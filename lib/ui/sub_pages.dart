import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'common.dart';
import 'voice_pages.dart';
import 'diff_pages.dart';
import 'extra_pages.dart';
import 'tabs.dart';

/// APP-05 診察券（REQ-VET-005-AC02）
class CardPage extends StatelessWidget {
  const CardPage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-05 診察券';
    final st = StoreScope.of(context);
    final o = st.me;
    if (o == null) return const Scaffold();
    return Scaffold(
      appBar: AppBar(title: const Text('診察券')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (o.members.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('診察券はまだありません'))),
        for (final m in o.members)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(colors: [Color(0xFF0B6E7F), Color(0xFF0F4B57)]),
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.white),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${clinics[m.clinic]}　会員証', style: const TextStyle(fontSize: 13, color: Colors.white70)),
                const SizedBox(height: 10),
                const Text('診察券番号', style: TextStyle(fontSize: 13, color: Colors.white70)),
                Text(m.no, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                Text('${o.name} 様'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                  child: Column(children: [
                    SizedBox(height: 60, width: double.infinity, child: CustomPaint(painter: BarcodePainter(m.no.replaceAll('-', '')))),
                    const SizedBox(height: 4),
                    Text(m.no.replaceAll('-', ''), style: const TextStyle(color: Colors.black, fontSize: 12, fontFamily: 'monospace')),
                  ]),
                ),
                const SizedBox(height: 6),
                const Text('受付でこの画面を見せてください', style: TextStyle(fontSize: 12, color: Colors.white70)),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// APP-06 QR読み取り（REQ-VET-005-AC01）
/// モック：カメラは使わず、読み取りの演出のあと、下で選んだ病院のQRとして登録する。
class QrPage extends StatefulWidget {
  const QrPage({super.key});
  @override
  State<QrPage> createState() => _QrPageState();
}

class _QrPageState extends State<QrPage> with SingleTickerProviderStateMixin {
  late final AnimationController anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
  final code = TextEditingController();
  String target = 'c1';
  String? err;

  @override
  void dispose() {
    anim.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> _scan(AppStore st) async {
    await st.scanQr(target);
    if (!mounted) return;
    if (st.me?.isMember(target) ?? false) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const CardPage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-06 QR読み取り';
    final st = StoreScope.of(context);
    final o = st.me;
    return Scaffold(
      appBar: AppBar(title: const Text('QRコードを読み取る')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('受付で提示されたQRコードを読み取ります。'),
        const SizedBox(height: 12),
        Center(
          child: Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
              border: Border.all(color: kAcc, width: 4),
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(colors: [Color(0xFF1D2B2F), Color(0xFF33474C)]),
            ),
            child: st.scanning
                ? AnimatedBuilder(
                    animation: anim,
                    builder: (_, __) => Stack(children: [
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(36),
                          child: Container(decoration: BoxDecoration(border: Border.all(color: Colors.white54, width: 2), borderRadius: BorderRadius.circular(8))),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 16 + anim.value * 170,
                        child: Container(height: 3, decoration: const BoxDecoration(color: kAcc, boxShadow: [BoxShadow(color: kAcc, blurRadius: 12)])),
                      ),
                      const Center(child: Text('読み取り中…', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                    ]),
                  )
                : const Center(child: Icon(Icons.photo_camera_outlined, size: 64, color: Colors.white54)),
          ),
        ),
        const SizedBox(height: 12),
        if (!st.scanning) ...[
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kAcc, minimumSize: const Size.fromHeight(48)),
            onPressed: () => _scan(st),
            child: const Text('カメラを起動して読み取る'),
          ),
          const SizedBox(height: 6),
          Row(children: [
            const Text('（モック）読み取るQR：', style: TextStyle(color: Colors.black54, fontSize: 13)),
            Expanded(
              child: DropdownButton<String>(
                isExpanded: true,
                value: target,
                items: [for (final e in clinics.entries) DropdownMenuItem(value: e.key, child: Text(e.value, style: const TextStyle(fontSize: 13)))],
                onChanged: (v) => setState(() => target = v ?? 'c1'),
              ),
            ),
          ]),
        ],
        const SizedBox(height: 4),
        const Text('スマホの標準カメラでQRを読み取っても、このアプリが開いて登録できます。', style: TextStyle(color: Colors.black54, fontSize: 13)),
        const SizedBox(height: 12),
        Section(title: '病院コードで登録', children: [
          const Text('QRが読めないときは、受付で伝えられた病院コードを入力してください。', style: TextStyle(color: Colors.black54, fontSize: 13)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: code, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(hintText: '例：SKR-1001', border: OutlineInputBorder(), isDense: true))),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () {
                final e = st.codeJoin(code.text);
                setState(() => err = e);
                if (e == null) Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const CardPage()));
              },
              child: const Text('登録'),
            ),
          ]),
          if (err != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(err!, style: const TextStyle(color: kBad))),
        ]),
        if (o != null && o.members.isNotEmpty)
          Section(title: '登録済みの病院', children: [
            for (final m in o.members) ListTile(contentPadding: EdgeInsets.zero, title: Text(clinics[m.clinic]!), subtitle: Text('診察券 ${m.no}')),
          ]),
      ]),
    );
  }
}

/// APP-08 ペット詳細
class PetDetailPage extends StatelessWidget {
  const PetDetailPage({super.key, required this.petId});
  final String petId;
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-08 ペット詳細';
    final st = StoreScope.of(context);
    final p = st.petOf(petId);
    if (p == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('ペットが見つかりません')));
    final rs = st.s.recs.where((r) => r.pet == p.id).toList()..sort((a, b) => a.next.compareTo(b.next));
    final vis = st.s.res.where((r) => r.pet == p.id && r.status == '来院').toList()..sort((a, b) => b.date.compareTo(a.date));
    return Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Section(children: [
          Row(children: [
            PetAvatar(p),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                Text('${p.sp}・${p.breed}\n${p.birth.replaceAll('-', '/')}生（${ageOf(p.birth, st.today)}）', style: const TextStyle(color: Colors.black54)),
              ]),
            ),
          ]),
        ]),
        Section(title: 'ワクチン・予防薬', children: [
          if (rs.isEmpty) const Text('記録はまだありません（病院で実施すると自動で入ります）', style: TextStyle(color: Colors.black54)),
          for (final r in rs)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(r.type, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('前回 ${r.date.replaceAll('-', '/')}・${shortClinic(r.clinic)}'),
              trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                const Text('次回予定', style: TextStyle(fontSize: 12, color: Colors.black54)),
                Text(jd(r.next), style: TextStyle(fontWeight: FontWeight.w800, color: r.next.compareTo(st.today) < 0 ? kBad : kAcc)),
              ]),
            ),
        ]),
        WeightSection(petId: p.id),
        PetExtraButtons(petId: p.id),
        TrimButton(petId: p.id),
        Section(title: '来院の履歴', children: [
          if (vis.isEmpty) const Text('アプリ導入後の来院がここに並びます', style: TextStyle(color: Colors.black54)),
          for (final v in vis) ListTile(contentPadding: EdgeInsets.zero, title: Text('${jd(v.date)} ${v.menu}'), subtitle: Text('${v.detail} ${clinics[v.clinic]}')),
        ]),
      ]),
    );
  }
}

/// APP-13 ペット登録（REQ-VET-006-AC02：複数のペットを登録できる）
class PetAddPage extends StatefulWidget {
  const PetAddPage({super.key});
  @override
  State<PetAddPage> createState() => _PetAddPageState();
}

class _PetAddPageState extends State<PetAddPage> {
  final name = TextEditingController();
  final breed = TextEditingController();
  String sp = '犬';
  String? birth;
  String? err;
  @override
  void dispose() {
    name.dispose();
    breed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-13 ペット登録';
    final st = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('ペットを追加')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: name, maxLength: 20, decoration: const InputDecoration(labelText: '名前 *', border: OutlineInputBorder())),
        const SizedBox(height: 4),
        const Text('動物種 *', style: TextStyle(fontWeight: FontWeight.w700)),
        Wrap(spacing: 8, children: [
          for (final x in st.s.cyc.keys) ChoiceChip(label: Text(x), selected: sp == x, onSelected: (_) => setState(() => sp = x)),
        ]),
        const SizedBox(height: 12),
        TextField(controller: breed, maxLength: 30, decoration: const InputDecoration(labelText: '品種', border: OutlineInputBorder())),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          icon: const Icon(Icons.cake_outlined),
          label: Text(birth == null ? '生年月日 *（選択）' : '生年月日 ${birth!.replaceAll('-', '/')}'),
          onPressed: () async {
            final today = parseDay(st.today);
            final d = await showDatePicker(
              context: context,
              initialDate: DateTime(today.year - 2, today.month, today.day),
              firstDate: DateTime(1995),
              lastDate: DateTime(today.year + 1),
            );
            if (d != null && mounted) setState(() => birth = fmtDay(d));
          },
        ),
        if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Notice(Text(err!), color: const Color(0xFFFDE5E1))),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            final e = st.addPet(name: name.text, sp: sp, breed: breed.text, birth: birth);
            if (e != null) {
              setState(() => err = e);
              return;
            }
            showToast('ペットを登録しました');
            Navigator.pop(context);
          },
          child: const Text('登録する'),
        ),
      ]),
    );
  }
}

/// APP-10 予約一覧（変更・取消・キャンセル待ち・カレンダー追加）
class MyResPage extends StatelessWidget {
  const MyResPage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-10 予約一覧';
    final st = StoreScope.of(context);
    final rs = st.s.res.where((r) => r.owner == st.s.session).toList()..sort((a, b) => (b.date + b.time).compareTo(a.date + a.time));
    final ws = st.s.wait.where((w) => w.owner == st.s.session).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('予約一覧')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (rs.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('予約はありません'))),
        for (final r in rs)
          Section(children: [
            Row(children: [
              Pill(r.status,
                  bg: r.status == '予約' ? kAcc : (r.status == '来院' ? kOk : kSoft),
                  fg: r.status == '予約' || r.status == '来院' ? Colors.white : Colors.black87),
              const Spacer(),
              Text(shortClinic(r.clinic), style: const TextStyle(color: Colors.black54)),
            ]),
            const SizedBox(height: 6),
            Text('${jd(r.date)} ${r.time}　${r.menu}${r.detail.isEmpty ? '' : '（${r.detail}）'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            Text('${st.petOf(r.pet)?.name ?? ''}・料金の目安 ${yen(priceOf(r.menu, r.detail))}〜', style: const TextStyle(color: Colors.black54)),
            if (r.status == '予約' && r.date == st.today && st.delayOf(r.clinic) > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Notice(Text('本日は約${st.delayOf(r.clinic)}分遅れています（${addMin(r.time, st.delayOf(r.clinic))} ごろの見込み）')),
              ),
            if (r.status == '予約' && r.date.compareTo(st.today) >= 0) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 6, children: [
                FilledButton.tonal(
                    onPressed: () {
                      st.startEdit(r.id);
                      Navigator.of(context).popUntil((x) => x.isFirst);
                    },
                    child: const Text('変更')),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: kBad, side: const BorderSide(color: kBad)),
                  onPressed: () => st.cancelMine(r.id),
                  child: const Text('取り消す'),
                ),
                OutlinedButton(onPressed: () => st.addToCalendar(r), child: const Text('カレンダーに追加')),
                r.q['done'] == '1'
                    ? OutlinedButton.icon(icon: const Icon(Icons.check, size: 16), onPressed: () => push(context, QuestionnairePage(resId: r.id)), label: const Text('問診票（送信済み）'))
                    : FilledButton(style: FilledButton.styleFrom(backgroundColor: kAcc), onPressed: () => push(context, QuestionnairePage(resId: r.id)), child: const Text('問診票を入力')),
              ]),
            ],
          ]),
        if (ws.isNotEmpty)
          Section(title: 'キャンセル待ち', children: [
            for (final w in ws)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${jd(w.date)} ${w.time} ${w.menu}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${clinics[w.clinic]}・登録 ${w.at}'),
                trailing: TextButton(onPressed: () => st.leaveWait(w.id), child: const Text('解除')),
              ),
          ]),
      ]),
    );
  }
}

/// APP-12 設定（REQ-VET-002 / 003 / 004）
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-12 設定';
    final st = StoreScope.of(context);
    final o = st.me;
    if (o == null) return const Scaffold();
    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Section(title: '${o.name} 様', children: [
          Text(o.email, style: const TextStyle(color: Colors.black54)),
          Text('会員：${o.members.isEmpty ? 'なし' : o.members.map((m) => clinics[m.clinic]).join('、')}', style: const TextStyle(color: Colors.black54)),
        ]),
        Section(children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('通知'),
            subtitle: Text(o.notif == 'granted' ? 'オン（プッシュ通知）' : 'オフ（アプリ内のみ）'),
            value: o.notif == 'granted',
            onChanged: (v) {
              st.setNotif(v);
              if (v) Navigator.of(context).popUntil((x) => x.isFirst);
            },
          ),
          const FontSizeTile(),
          ListTile(contentPadding: EdgeInsets.zero, title: const Text('利用規約・プライバシーポリシー'), subtitle: Text('第${o.consentVer}版に同意済み')),
          ListTile(contentPadding: EdgeInsets.zero, title: const Text('診察券'), trailing: const Icon(Icons.chevron_right), onTap: () => push(context, const CardPage())),
          const FamilyTile(),
          ListTile(contentPadding: EdgeInsets.zero, title: const Text('病院を追加（QR読み取り）'), trailing: const Icon(Icons.chevron_right), onTap: () => push(context, const QrPage())),
        ]),
        OutlinedButton(
            onPressed: () {
              Navigator.of(context).popUntil((x) => x.isFirst);
              st.logout();
            },
            child: const Text('ログアウト')),
        const SizedBox(height: 10),
        if (o.deleteAt != null)
          Notice(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('削除を申請済みです。${jd(o.deleteAt!)}までに削除し、完了をお知らせします。'),
            TextButton(onPressed: st.undoDelete, child: const Text('申請を取り消す')),
          ]))
        else
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: kBad, side: const BorderSide(color: kBad)),
            onPressed: () => _confirmDelete(context, st),
            child: const Text('アカウントを削除する'),
          ),
      ]),
    );
  }

  Future<void> _confirmDelete(BuildContext context, AppStore st) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('アカウントを削除しますか', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('削除を申請すると、30日以内に飼い主情報・ペット・予約・予防の記録をすべて削除し、完了をお知らせします。申請後もしばらくは取り消せます。'),
          const SizedBox(height: 16),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: kBad), onPressed: () => Navigator.pop(c, true), child: const Text('削除を申請する')),
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('やめる')),
        ]),
      ),
    );
    if (ok == true) st.requestDelete();
  }
}
