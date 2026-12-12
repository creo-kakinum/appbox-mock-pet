import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'common.dart';
import 'tabs.dart';

const _faces = ['悪い', 'ふつう', 'よい'];
const _faceIcons = [Icons.sentiment_very_dissatisfied, Icons.sentiment_neutral, Icons.sentiment_very_satisfied];
const _faceColors = [kBad, Color(0xFFE8A13C), kOk];

/// APP-26 体調日記（毎日の様子を3タップで記録）
class DiaryPage extends StatefulWidget {
  const DiaryPage({super.key});
  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> {
  String? pet;
  int appetite = 2, energy = 2, stool = 2;
  final note = TextEditingController();
  String? loadedFor;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-26 体調日記';
    final st = StoreScope.of(context);
    final ps = st.myPets;
    if (ps.isEmpty) return Scaffold(appBar: AppBar(title: const Text('体調日記')), body: const Center(child: Text('ペットを登録してください')));
    final pid = pet ?? ps.first.id;
    if (loadedFor != pid) {
      loadedFor = pid;
      final e = st.diaryOn(pid, st.today);
      appetite = e?.appetite ?? 2;
      energy = e?.energy ?? 2;
      stool = e?.stool ?? 2;
      note.text = e?.note ?? '';
    }
    final hist = st.diaryOf(pid).reversed.take(14).toList();
    Widget row(String label, int v, void Function(int) on) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            SizedBox(width: 64, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
            for (var i = 2; i >= 0; i--)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: v == i ? _faceColors[i] : null,
                      foregroundColor: v == i ? Colors.white : Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                    onPressed: () => setState(() => on(i)),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(_faceIcons[i], size: 22), Text(_faces[i], style: const TextStyle(fontSize: 11))]),
                  ),
                ),
              ),
          ]),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('体調日記')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 8, children: [for (final p in ps) ChoiceChip(label: Text(p.name), selected: p.id == pid, onSelected: (_) => setState(() => pet = p.id))]),
        const SizedBox(height: 8),
        Section(title: '今日（${jd(st.today)}）の様子', children: [
          row('食欲', appetite, (v) => appetite = v),
          row('元気', energy, (v) => energy = v),
          row('うんち', stool, (v) => stool = v),
          const SizedBox(height: 6),
          TextField(controller: note, maxLength: 100, decoration: const InputDecoration(labelText: 'ひとことメモ（任意）', border: OutlineInputBorder(), isDense: true)),
          FilledButton(onPressed: () => st.saveDiary(pid, appetite, energy, stool, note.text), child: const Text('記録する')),
        ]),
        const Text('気になる記録があれば、Web問診票に自動で添付されます。', style: TextStyle(color: Colors.black54, fontSize: 13)),
        const SizedBox(height: 12),
        const Text('最近の記録', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        if (hist.isEmpty) const Text('まだ記録がありません', style: TextStyle(color: Colors.black54)),
        for (final d in hist)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: d.concern ? kAcc : const Color(0xFFD6E1E3))),
            child: Row(children: [
              SizedBox(width: 72, child: Text(jd(d.date), style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final v in [d.appetite, d.energy, d.stool]) Padding(padding: const EdgeInsets.only(right: 4), child: Icon(_faceIcons[v], color: _faceColors[v], size: 20)),
              const SizedBox(width: 6),
              Expanded(child: Text(d.note, style: const TextStyle(fontSize: 12, color: Colors.black54), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        const Text('アイコンの並び：食欲・元気・うんち', style: TextStyle(fontSize: 12, color: Colors.black54)),
      ]),
    );
  }
}

/// APP-27 トリミングカルテ（前回のスタイルと好み）
class TrimPage extends StatefulWidget {
  const TrimPage({super.key, required this.petId});
  final String petId;
  @override
  State<TrimPage> createState() => _TrimPageState();
}

class _TrimPageState extends State<TrimPage> {
  final style = TextEditingController();
  final note = TextEditingController();
  bool loaded = false;
  static const styles = ['テディベアカット', 'サマーカット', 'ライオンカット', 'シャンプーのみ', '部分カット（顔・足・おしり）'];

  @override
  void dispose() {
    style.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-27 トリミングカルテ';
    final st = StoreScope.of(context);
    final p = st.petOf(widget.petId);
    if (p == null) return const Scaffold();
    if (!loaded) {
      loaded = true;
      style.text = p.trimStyle;
      note.text = p.trimNote;
    }
    final hist = st.trimHistory(p.id);
    return Scaffold(
      appBar: AppBar(title: Text('${p.name}のトリミングカルテ')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Section(title: 'いつものスタイル', children: [
          Wrap(spacing: 6, runSpacing: 4, children: [
            for (final x in styles) ActionChip(label: Text(x, style: const TextStyle(fontSize: 12)), onPressed: () => setState(() => style.text = x)),
          ]),
          const SizedBox(height: 8),
          TextField(controller: style, decoration: const InputDecoration(labelText: 'スタイル', border: OutlineInputBorder(), isDense: true)),
          const SizedBox(height: 8),
          TextField(controller: note, maxLines: 3, decoration: const InputDecoration(labelText: '好み・苦手なこと（トリマーに伝わります）', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => st.saveTrim(p.id, style.text, note.text), child: const Text('カルテを保存')),
        ]),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kAcc, minimumSize: const Size.fromHeight(48)),
          onPressed: () {
            st.saveTrim(p.id, style.text, note.text);
            Navigator.of(context).popUntil((r) => r.isFirst);
            st.rebookTrim(p.id);
          },
          child: const Text('前回と同じ内容で予約する'),
        ),
        const SizedBox(height: 16),
        const Text('トリミングの履歴', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        if (hist.isEmpty) const Text('まだ履歴がありません', style: TextStyle(color: Colors.black54)),
        for (final r in hist)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.content_cut, color: kPri),
            title: Text('${jd(r.date)}　${r.detail.isEmpty ? 'トリミング' : r.detail}'),
            subtitle: Text('${clinics[r.clinic]}・次回の目安 ${jd(addDays(r.date, 45))}ごろ'),
          ),
      ]),
    );
  }
}

/// APP-28 来院後アンケート
class SurveyPage extends StatefulWidget {
  const SurveyPage({super.key, required this.survey});
  final Survey survey;
  @override
  State<SurveyPage> createState() => _SurveyPageState();
}

class _SurveyPageState extends State<SurveyPage> {
  int? score;
  final Set<String> tags = {};
  final comment = TextEditingController();
  static const good = ['説明がわかりやすい', '待ち時間が短い', 'スタッフが親切', '院内が清潔', 'アプリが便利'];

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-28 来院後アンケート';
    final st = StoreScope.of(context);
    final x = widget.survey;
    return Scaffold(
      appBar: AppBar(title: const Text('アンケート')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${jd(x.date)} ${clinics[x.clinic]}', style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 8),
        const Text('この病院を家族や友人にすすめたいと思いますか？', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 10),
        Wrap(spacing: 4, runSpacing: 4, children: [
          for (var i = 0; i <= 10; i++)
            SizedBox(
              width: 44,
              height: 44,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, backgroundColor: score == i ? kPri : null, foregroundColor: score == i ? Colors.white : Colors.black87),
                onPressed: () => setState(() => score = i),
                child: Text('$i'),
              ),
            ),
        ]),
        const Row(children: [Text('すすめない', style: TextStyle(fontSize: 12, color: Colors.black54)), Spacer(), Text('ぜひすすめたい', style: TextStyle(fontSize: 12, color: Colors.black54))]),
        const SizedBox(height: 14),
        const Text('よかった点（複数選択）', style: TextStyle(fontWeight: FontWeight.w700)),
        Wrap(spacing: 6, children: [
          for (final t in good) FilterChip(label: Text(t), selected: tags.contains(t), onSelected: (v) => setState(() => v ? tags.add(t) : tags.remove(t))),
        ]),
        const SizedBox(height: 10),
        TextField(controller: comment, maxLines: 3, maxLength: 200, decoration: const InputDecoration(labelText: 'ご意見・ご要望（任意）', border: OutlineInputBorder())),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: score == null
              ? null
              : () {
                  st.answerSurvey(x, score!, tags.join('、'), comment.text);
                  Navigator.pop(context);
                },
          child: const Text('送信する'),
        ),
        TextButton(
            onPressed: () {
              st.skipSurvey(x);
              Navigator.pop(context);
            },
            child: const Text('今回は回答しない')),
      ]),
    );
  }
}

/// ホームに出すお願い・おすすめのカード
class HomeCards extends StatelessWidget {
  const HomeCards({super.key});
  @override
  Widget build(BuildContext context) {
    final st = StoreScope.of(context);
    final sv = st.pendingSurvey;
    ({Pet pet, ({String title, String body}) adv})? hc;
    for (final p in st.myPets) {
      final a = st.healthAdvice(p);
      if (a != null) {
        hc = (pet: p, adv: a);
        break;
      }
    }
    final hcF = hc;
    final booked = hcF != null && st.myUpcomingRes().any((r) => r.pet == hcF.pet.id && r.detail == '健康診断');
    return Column(children: [
      if (sv != null)
        Section(border: kAcc, children: [
          const Text('アンケートのお願い', style: TextStyle(fontWeight: FontWeight.w800)),
          Text('${jd(sv.date)}のご来院について、1分で終わるアンケートにご協力ください。', style: const TextStyle(color: Colors.black54, fontSize: 13)),
          const SizedBox(height: 6),
          FilledButton(onPressed: () => push(context, SurveyPage(survey: sv)), child: const Text('回答する')),
        ]),
      if (hcF != null && !booked)
        Section(children: [
          Row(children: [
            const Icon(Icons.health_and_safety_outlined, color: kPri),
            const SizedBox(width: 6),
            Expanded(child: Text(hcF.adv.title, style: const TextStyle(fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 4),
          Text(hcF.adv.body, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 8),
          FilledButton.tonal(onPressed: () => st.startHealthCheck(hcF.pet), child: const Text('健康診断を予約する')),
        ]),
    ]);
  }
}
