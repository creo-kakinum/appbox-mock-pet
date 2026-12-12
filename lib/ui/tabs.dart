import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'ai_page.dart';
import 'diff_pages.dart';
import 'extra_pages.dart';
import 'more_pages.dart';
import 'common.dart';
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
        title: Text(st.tab == 2 && st.draft.editId != null ? '予約の変更' : titles[st.tab]),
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
    return Card(
      elevation: 0,
      color: kAi,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => st.setTab(3),
        child: const Padding(
          padding: EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Pill('AI相談', bg: Colors.white, fg: kAiInk),
            SizedBox(height: 6),
            Text('予約や予防のこと、AIに聞けます', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            Text('「来週の土曜に予防の予約を取りたい」など。診断や薬の判断はしません。', style: TextStyle(color: Colors.black54, fontSize: 13)),
          ]),
        ),
      ),
    );
  }
}

/// APP-04 ホーム
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-04 ホーム';
    final st = StoreScope.of(context);
    final o = st.me!;
    if (o.members.isEmpty) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('病院とつながりましょう', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('受付で見せてもらうQRコードを読み取ると、診察券がアプリに入り、予防の記録が届くようになります。'),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kAcc),
                  onPressed: () => push(context, const QrPage()),
                  child: const Text('QRコードを読み取る')),
            ),
          ]),
        ),
        const AiCard(),
      ]);
    }
    final rs = st.myUpcomingRes();
    final nr = rs.isEmpty ? null : rs.first;
    final ups = st.upcoming().take(3).toList();
    final pets = st.myPets;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const HomeCards(),
      const HomeMenu(),
      if (nr != null)
        Section(border: kAcc, children: [
          const Pill('次の予約', bg: kAcc, fg: Colors.white),
          const SizedBox(height: 6),
          Text('${jd(nr.date)} ${nr.time}　${nr.menu}${nr.detail.isEmpty ? '' : '（${nr.detail}）'}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          Text('${clinics[nr.clinic]}・${st.petOf(nr.pet)?.name ?? ''}', style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            FilledButton.tonal(onPressed: () => st.addToCalendar(nr), child: const Text('カレンダーに追加')),
            OutlinedButton(onPressed: () => push(context, const MyResPage()), child: const Text('予約の確認・変更')),
          ]),
        ]),
      Section(title: '予防の予定', children: [
        if (ups.isEmpty) const Text('予定はまだありません（病院で予防を受けると自動で入ります）', style: TextStyle(color: Colors.black54)),
        for (final r in ups)
          Builder(builder: (_) {
            final p = st.petOf(r.pet)!;
            final d = diffDays(st.today, r.next);
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Avatar(p.name, pets.indexOf(p), size: 40),
              title: Text('${p.name}・${r.type}', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(jd(r.next)),
              trailing: Text(d < 0 ? '超過' : d == 0 ? '今日' : 'あと$d日',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kAcc)),
            );
          }),
        const SizedBox(height: 6),
        SizedBox(width: double.infinity, child: FilledButton.tonal(onPressed: () => st.setTab(2), child: const Text('予約する'))),
      ]),
      const AiCard(),
    ]);
  }
}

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
              leading: Avatar(p.name, i),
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
            onTap: () => st.openNote(n),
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
