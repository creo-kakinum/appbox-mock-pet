import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'ai_page.dart';
import 'diff_pages.dart';
import 'extra_pages.dart';
import 'more_pages.dart';
import 'common.dart';
import 'voice_pages.dart';
import 'sub_pages.dart';

/// ホーム・健康手帳・予約・AI相談・お知らせの5タブ（設定は右上）
class Shell extends StatelessWidget {
  const Shell({super.key});
  static const titles = ['ホーム', 'ペット健康手帳', '予約', 'AI相談', 'お知らせ'];
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final un = st.unread;
    final body = switch (st.tab) {
      0 => const HomeTab(),
      1 => const PetsTab(),
      2 => const ReserveTab(),
      3 => const AiTab(),
      _ => const InboxTab(),
    };
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leading: const Center(child: AppLogo()),
        title: Text(st.tab == 0 ? 'さくら動物病院' : st.tab == 2 && st.draft.editId != null ? '予約の変更' : titles[st.tab]),
        actions: [IconButton(icon: const Icon(Icons.settings_outlined), onPressed: () => push(context, const SettingsPage()))],
      ),
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: st.tab,
        onDestinationSelected: st.setTab,
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'ホーム'),
          const NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: '健康手帳'),
          const NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: '予約'),
          const NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'AI相談'),
          NavigationDestination(
              icon: Badge(isLabelVisible: un > 0, label: Text('$un'), child: const Icon(Icons.notifications_outlined)),
              selectedIcon: Badge(isLabelVisible: un > 0, label: Text('$un'), child: const Icon(Icons.notifications)),
              label: 'お知らせ'),
        ],
      ),
    );
  }
}

void push(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

class AiCard extends StatelessWidget {
  const AiCard({super.key});
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.read(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(colors: [Color(0xFFF1ECFF), Color(0xFFE7F4FF)]),
        boxShadow: kShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => st.setTab(3),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(colors: [Color(0xFF7B5CF0), Color(0xFF4B8CF0)])),
                child: const Icon(Icons.chat_bubble_outline, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('予約や予防のこと、AIに聞けます', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk)),
                  SizedBox(height: 2),
                  Text('「来週の土曜に予防の予約を取りたい」など。診断や薬の判断はしません。', style: TextStyle(color: kMute, fontSize: 12)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: kMute),
            ]),
          ),
        ),
      ),
    );
  }
}

/// APP-04 ホーム
class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String? sel;
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-04 ホーム';
    final st = StoreScope.of(context);
    final o = st.me!;
    final first = o.name.split(RegExp(r'\s')).first;
    final greet = Padding(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(jd(st.today), style: const TextStyle(color: kMute, fontSize: 13)),
        const SizedBox(height: 2),
        Text('こんにちは、$firstさん', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
      ]),
    );
    if (o.members.isEmpty) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        greet,
        HeroBox(children: [
          const Text('病院とつながりましょう', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('受付で見せてもらうQRコードを読み取ると、診察券がアプリに入り、予防の記録が届くようになります。',
              style: TextStyle(color: Colors.white, height: 1.5)),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: heroBtn('QRコードを読み取る', () => push(context, const QrPage()), white: true)),
        ]),
        const AiCard(),
      ]);
    }
    final pets = st.myPets;
    final p = pets.where((x) => x.id == sel).firstOrNull ?? pets.firstOrNull;
    final rs = st.myUpcomingRes();
    final nr = rs.isEmpty ? null : rs.first;
    final nx = p == null ? null : st.upcoming().where((r) => r.pet == p.id).firstOrNull;
    final d = nx == null ? 0 : diffDays(st.today, nx.next);
    return ListView(padding: const EdgeInsets.all(16), children: [
      greet,
      const DelayCard(),
      const UnpaidBillCard(),
      SizedBox(
        height: 78,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final x in pets)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: () => setState(() => sel = x.id),
                child: Column(children: [
                  PetAvatar(x, size: 48, ring: x == p ? kPri : Colors.transparent),
                  const SizedBox(height: 4),
                  Text(x.name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: x == p ? kInk : kMute)),
                ]),
              ),
            ),
          GestureDetector(
            onTap: () => push(context, const PetAddPage()),
            child: Column(children: [
              Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFCAD8DB), width: 2)),
                child: const Icon(Icons.add, color: kMute),
              ),
              const SizedBox(height: 4),
              const Text('追加', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kMute)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 6),
      if (p != null)
        HeroBox(children: [
          Row(children: [
            PetAvatar(p, size: 56, ring: Colors.white.withValues(alpha: .4)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                Text('${p.sp}・${p.breed}・${ageOf(p.birth, st.today)}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nx == null ? '予防の記録' : '次の予防', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                Text(nx?.type ?? 'まだありません', style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                if (nx != null) Text('予定日 ${jd(nx.next)}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
            if (nx != null)
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: d < 0 ? '期限切れ' : d == 0 ? '今日' : '$d',
                      style: TextStyle(fontSize: d <= 0 ? 30 : 44, fontWeight: FontWeight.w800, height: 1)),
                  if (d > 0) const TextSpan(text: ' 日後', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                ]),
                style: const TextStyle(color: Colors.white),
              ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            if (nx != null) ...[
              Expanded(child: heroBtn('予約する', () => st.startPrevention(p, nx.type), white: true)),
              const SizedBox(width: 8),
            ],
            Expanded(child: heroBtn('健康手帳', () => push(context, PetDetailPage(petId: p.id)))),
          ]),
        ]),
      const HomeCards(),
      if (nr != null) ...[
        SecHead('次の予約', action: 'すべて見る', onTap: () => push(context, const MyResPage())),
        Section(children: [
          Row(children: [
            Container(
              width: 58,
              height: 62,
              decoration: BoxDecoration(color: const Color(0xFFFDEAE4), borderRadius: BorderRadius.circular(14)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('${parseDay(nr.date).month}月', style: const TextStyle(color: kAcc, fontSize: 11, fontWeight: FontWeight.w700)),
                Text('${parseDay(nr.date).day}', style: const TextStyle(color: kAcc, fontSize: 22, fontWeight: FontWeight.w800, height: 1.1)),
                Text('${weekdayJa[weekdayOf(nr.date) - 1]}曜', style: const TextStyle(color: kAcc, fontSize: 11, fontWeight: FontWeight.w700)),
              ]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${nr.time}　${nr.menu}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text('${st.petOf(nr.pet)?.name ?? ''}${nr.detail.isEmpty ? '' : '・${nr.detail}'}\n${clinics[nr.clinic]}',
                    style: const TextStyle(color: kMute, fontSize: 13)),
              ]),
            ),
            IconButton.filledTonal(
                tooltip: 'カレンダーに追加', onPressed: () => st.addToCalendar(nr), icon: const Icon(Icons.event_available_outlined)),
          ]),
        ]),
      ],
      const HomeMenu(),
      const SecHead('AI相談'),
      const AiCard(),
    ]);
  }
}

/// ホームのヒーローカード（グラデーション）
class HeroBox extends StatelessWidget {
  const HeroBox({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0E8A9C), kPri, Color(0xFF09505C)]),
          boxShadow: const [BoxShadow(color: Color(0x660B6E7F), blurRadius: 30, spreadRadius: -18, offset: Offset(0, 16))],
        ),
        child: Stack(children: [
          Positioned(right: -30, top: -30, child: _bubble(150, .08)),
          Positioned(right: 40, bottom: -60, child: _bubble(120, .06)),
          Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children)),
        ]),
      );
  static Widget _bubble(double s, double a) => Container(
      width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: a)));
}

Widget heroBtn(String label, VoidCallback onTap, {bool white = false}) => FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: white ? Colors.white : Colors.white.withValues(alpha: .16),
        foregroundColor: white ? kPri : Colors.white,
        minimumSize: const Size.fromHeight(46),
        elevation: 0,
      ),
      onPressed: onTap,
      child: Text(label),
    );

String ageOf(String birth, String today) {
  final y = diffDays(birth, today) / 365.25;
  return y >= 1 ? '${y.floor()}歳' : '${(y * 12).floor()}か月';
}

/// APP-07 ペット健康手帳（REQ-VET-006）
class PetsTab extends StatelessWidget {
  const PetsTab({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-07 ペット健康手帳';
    final st = StoreScope.of(context);
    final ps = st.myPets;
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (ps.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('ペットが登録されていません'))),
      for (var i = 0; i < ps.length; i++)
        Builder(builder: (_) {
          final p = ps[i];
          final rs = st.s.recs.where((r) => r.pet == p.id).toList()..sort((a, b) => a.next.compareTo(b.next));
          return Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFD6E1E3))),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: PetAvatar(p),
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              subtitle: Text('${p.sp}・${p.breed}・${ageOf(p.birth, st.today)}'
                  '${rs.isEmpty ? '' : '\n次回 ${rs.first.type} ${jd(rs.first.next)}'}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => push(context, PetDetailPage(petId: p.id)),
            ),
          );
        }),
      FilledButton.tonal(onPressed: () => push(context, const PetAddPage()), child: const Text('＋ ペットを追加')),
    ]);
  }
}

/// APP-09 予約（REQ-VET-008 / 009）
class ReserveTab extends StatelessWidget {
  const ReserveTab({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-09 予約';
    final st = StoreScope.of(context);
    final o = st.me!;
    if (o.members.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('病院の会員登録をすると予約できます'),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => push(context, const QrPage()), child: const Text('QRを読み取る')),
        ]),
      );
    }
    st.normalizeDraft();
    final d = st.draft;
    final days = List.generate(28, (i) => addDays(st.today, i + 1));
    final types = st.typesFor(d.pet);
    final closed = d.date == null || st.isClosed(d.clinic!, d.date!);
    Text label(String t) => Text(t, style: const TextStyle(fontWeight: FontWeight.w700));
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (d.fromNotice) Notice(Text('通知から開きました：「${d.detail ?? d.menu}」を選択済みです')),
      if (d.editId != null) const Notice(Text('予約を変更しています。日時やメニューを選び直してください。')),
      if (o.members.length > 1) ...[
        label('病院'),
        const SizedBox(height: 4),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [for (final m in o.members) ButtonSegment(value: m.clinic, label: Text(shortClinic(m.clinic)))],
          selected: {d.clinic!},
          onSelectionChanged: (v) => st.updateDraft((x) => x
            ..clinic = v.first
            ..date = null
            ..time = null),
        ),
      ] else
        Text('${clinics[d.clinic]}（$kHours）', style: const TextStyle(color: Colors.black54)),
      const SizedBox(height: 12),
      label('メニュー'),
      const SizedBox(height: 4),
      SegmentedButton<String>(
        showSelectedIcon: false,
        segments: [for (final m in kMenus) ButtonSegment(value: m, label: Text(m))],
        selected: {d.menu},
        onSelectionChanged: (v) => st.updateDraft((x) => x
          ..menu = v.first
          ..time = null),
      ),
      const SizedBox(height: 12),
      label('ペット'),
      if (st.myPets.isEmpty)
        Notice(Row(children: [
          const Expanded(child: Text('先にペットを登録してください')),
          FilledButton(onPressed: () => push(context, const PetAddPage()), child: const Text('登録')),
        ]))
      else
        Wrap(spacing: 8, children: [
          for (final p in st.myPets)
            ChoiceChip(label: Text(p.name), selected: p.id == d.pet, onSelected: (_) => st.updateDraft((x) => x
            ..pet = p.id
            ..extraPets.remove(p.id))),
        ]),
      if (st.myPets.length > 1 && d.editId == null) ...[
        const SizedBox(height: 6),
        const Text('一緒に予約する子（多頭まとめ予約）', style: TextStyle(fontSize: 13, color: Colors.black54)),
        Wrap(spacing: 8, children: [
          for (final p in st.myPets.where((p) => p.id != d.pet))
            FilterChip(
              label: Text(p.name),
              selected: d.extraPets.contains(p.id),
              onSelected: (v) => st.updateDraft((x) => v ? x.extraPets.add(p.id) : x.extraPets.remove(p.id)),
            ),
        ]),
      ],
      if (d.menu == 'トリミング' && (st.petOf(d.pet)?.trimStyle.isNotEmpty ?? false)) ...[
        const SizedBox(height: 8),
        Notice(Text('カルテのスタイル：${st.petOf(d.pet)!.trimStyle}${st.petOf(d.pet)!.trimNote.isEmpty ? '' : '\n${st.petOf(d.pet)!.trimNote}'}'), color: kSoft),
      ],
      if (d.menu == '予防' && types.isNotEmpty) ...[
        const SizedBox(height: 12),
        label('予防の種類'),
        Wrap(spacing: 8, children: [
          for (final t in types) ChoiceChip(label: Text(t), selected: t == d.detail, onSelected: (_) => st.updateDraft((x) => x.detail = t)),
        ]),
      ],
      const SizedBox(height: 12),
      label('日付'),
      const SizedBox(height: 4),
      SizedBox(
        height: 66,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: days.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (_, i) {
            final day = days[i];
            final c = st.isClosed(d.clinic!, day);
            final sel = day == d.date;
            final x = parseDay(day);
            return InkWell(
              onTap: c
                  ? null
                  : () => st.updateDraft((y) => y
                    ..date = day
                    ..time = null),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 54,
                decoration: BoxDecoration(
                  color: sel ? kPri : (c ? const Color(0xFFEEF3F4) : Colors.white),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFD6E1E3)),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('${x.month}月', style: TextStyle(fontSize: 11, color: sel ? Colors.white : Colors.black54)),
                  Text('${x.day}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: sel ? Colors.white : (c ? Colors.black38 : Colors.black87))),
                  Text(c ? '休診' : weekdayJa[x.weekday - 1], style: TextStyle(fontSize: 11, color: sel ? Colors.white : Colors.black54)),
                ]),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 12),
      label('時間${d.date == null ? '' : '（${jd(d.date!)}）'}'),
      const SizedBox(height: 4),
      if (closed)
        const Notice(Text('休診日です。別の日を選んでください。'))
      else
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 1.7,
          children: [
            for (final t in kTimes)
              Builder(builder: (_) {
                final full = st.isFull(d.clinic!, d.date!, t, d.menu, exceptId: d.editId);
                final sel = t == d.time;
                return OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: sel ? kAcc : (full ? const Color(0xFFEEF3F4) : null),
                    foregroundColor: sel ? Colors.white : (full ? Colors.black38 : Colors.black87),
                  ),
                  onPressed: () => st.updateDraft((x) => x.time = t),
                  child: Text(full ? '$t\n満' : '$t\n${crowdShort(st, d.clinic!, d.date!, t)}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, height: 1.1)),
                );
              }),
          ],
        ),
      PriceLine(menu: d.menu, detail: d.detail),
      const SizedBox(height: 16),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: kAcc, minimumSize: const Size.fromHeight(48)),
        onPressed: () => _book(context, st),
        child: Text(d.editId != null ? 'この内容に変更する' : '予約を確定する'),
      ),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => push(context, const MyResPage()), child: const Text('自分の予約一覧')),
    ]);
  }

  Future<void> _book(BuildContext context, AppStore st) async {
    final r = st.book();
    if (r == null) {
      push(context, const MyResPage());
      return;
    }
    if (r != 'full') {
      showToast(r);
      return;
    }
    final d = st.draft;
    final already = st.alreadyWaiting;
    final join = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${jd(d.date!)} ${d.time} は満枠です'),
        content: Text(already ? 'この枠のキャンセル待ちに登録済みです。' : 'キャンセル待ちに登録すると、空きが出たときに登録順でお知らせします。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('閉じる')),
          if (!already) FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('キャンセル待ちに登録')),
        ],
      ),
    );
    if (join == true) st.joinWait();
  }
}

/// APP-11 お知らせ（REQ-VET-010、REQ-VET-002-AC01）
class InboxTab extends StatelessWidget {
  const InboxTab({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-11 お知らせ';
    final st = StoreScope.of(context);
    final ns = st.myNotes;
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (st.me!.notif != 'granted')
        Notice(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('通知はオフです。病院からのお知らせと予防の案内は、この一覧で確認できます。'),
          TextButton(onPressed: () => st.setNotif(true), child: const Text('通知をオンにする')),
        ])),
      if (ns.any((n) => !n.read)) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: st.readAll, child: const Text('すべて既読にする'))),
      if (ns.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('お知らせはまだありません'))),
      for (final n in ns)
        Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16), side: BorderSide(color: n.read ? const Color(0xFFD6E1E3) : kAcc)),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => openNoteTarget(context, st, n),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Pill(n.kind,
                      bg: n.kind == 'リマインド' ? kAcc : (n.kind == 'キャンセル待ち' ? kWarn : kSoft),
                      fg: n.kind == 'リマインド' ? Colors.white : Colors.black87),
                  const SizedBox(width: 6),
                  if (!n.read) const Pill('未読', bg: kBad, fg: Colors.white),
                  const Spacer(),
                  Text(jd(n.date), style: const TextStyle(color: Colors.black54, fontSize: 13)),
                ]),
                const SizedBox(height: 6),
                Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(n.body),
                if (n.link != null)
                  const Padding(padding: EdgeInsets.only(top: 4), child: Text('予約画面へ ›', style: TextStyle(color: kPri, fontWeight: FontWeight.w700))),
              ]),
            ),
          ),
        ),
    ]);
  }
}
