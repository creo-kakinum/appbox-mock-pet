import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../core/dates.dart';
import 'ai_mock.dart';
import 'data_source.dart';
import 'models.dart';
import 'seed.dart';

/// 画面とロジックの中心。画面はこのクラスだけを見る（REQ-VET-028）。
/// モックのため、外部のサーバー・AI・カメラには接続せず、すべて端末内の模擬データで動く。
class AppStore extends ChangeNotifier {
  AppStore(this.ds);

  final DataSource ds;
  late AppState s;
  bool ready = false;

  /// アプリを開いているときに届いた通知（画面上部のバナー）
  Note? push;
  Timer? _pushTimer;

  final _toasts = StreamController<String>.broadcast();
  Stream<String> get toasts => _toasts.stream;

  int tab = 0;
  ResDraft draft = ResDraft();
  String authView = 'welcome'; // welcome / signup / login
  String? pendingJoin;
  bool scanning = false;
  bool showOsDialog = false;

  /// 起動時のスプラッシュ画面を表示中か
  bool splash = true;

  void endSplash() {
    splash = false;
    notifyListeners();
  }

  /// アプリの再起動（操作パネル：スプラッシュから表示し直す）
  void restartApp() {
    splash = true;
    push = null;
    notifyListeners();
  }

  // AI相談（端末メモリ内のみ）
  final List<ChatMsg> chat = [];
  bool chatBusy = false;
  bool _stop = false;

  final Random _rnd = Random();

  Future<void> init() async {
    final j = await ds.load();
    try {
      s = j == null ? seed('B') : AppState.fromJson(j);
    } catch (_) {
      s = seed('B');
    }
    ready = true;
    notifyListeners();
  }

  void _commit() {
    notifyListeners();
    ds.save(s.toJson());
  }

  void toast(String m) => _toasts.add(m);
  String _id(String p) => '$p${DateTime.now().microsecondsSinceEpoch}${_rnd.nextInt(999)}';

  // ---------- 参照 ----------
  String get today => s.today;
  Owner? get me {
    final id = s.session;
    if (id == null) return null;
    final o = s.owners[id];
    return (o == null || o.deleted) ? null : o;
  }

  bool get meDeleted => s.session != null && (s.owners[s.session]?.deleted ?? false);
  List<Pet> petsOf(String? owner) => s.pets.where((p) => p.owner == owner).toList();
  List<Pet> get myPets => petsOf(s.session);
  Pet? petOf(String? id) {
    for (final p in s.pets) {
      if (p.id == id) return p;
    }
    return null;
  }

  bool isMember(String? owner, String c) => s.owners[owner]?.isMember(c) ?? false;
  List<Note> get myNotes => s.notes.where((n) => n.owner == s.session).toList().reversed.toList();
  int get unread => myNotes.where((n) => !n.read).length;
  bool isClosed(String c, String date) =>
      (s.closed[c] ?? const []).contains(date) || (s.closedWd[c] ?? const []).contains(weekdayOf(date));
  int capOf(String c, String menu) => s.caps[c]?[menu] ?? 0;
  int used(String c, String date, String time, String menu, {String? exceptId}) => s.res
      .where((r) => r.clinic == c && r.date == date && r.time == time && r.menu == menu && r.status != '取消' && r.id != exceptId)
      .length;
  bool isFull(String c, String date, String time, String menu, {String? exceptId}) =>
      used(c, date, time, menu, exceptId: exceptId) >= capOf(c, menu);
  List<String> typesFor(String? petId) => (s.cyc[petOf(petId)?.sp ?? '犬'] ?? const {}).keys.toList();
  String ownerName(String id) => s.owners[id]?.name ?? '（不明）';

  List<Rec> upcoming() {
    final o = me;
    if (o == null) return [];
    final l = s.recs.where((r) => petOf(r.pet)?.owner == o.id && o.isMember(r.clinic)).toList()
      ..sort((a, b) => a.next.compareTo(b.next));
    return l;
  }

  List<Reservation> myUpcomingRes() {
    final l = s.res.where((r) => r.owner == s.session && r.status == '予約' && r.date.compareTo(today) >= 0).toList()
      ..sort((a, b) => (a.date + a.time).compareTo(b.date + b.time));
    return l;
  }

  void _ext(String m) => s.extlog.insert(0, '$today $m');

  // ---------- 通知（REQ-002 / 007 / 010） ----------
  void _notify(String ownerId, {required String title, required String body, required String kind, ResLink? link, String? go}) {
    final o = s.owners[ownerId];
    if (o == null || o.deleted) return;
    if (!o.app) {
      _ext('${o.name} 様はアプリ未登録のため、電話（${o.phone.isEmpty ? '番号未登録' : o.phone}）での連絡リストに追加：$title');
      return;
    }
    final n = Note(id: _id('n'), owner: ownerId, date: today, title: title, body: body, kind: kind, link: link, go: go);
    s.notes.add(n);
    if (ownerId == s.session && o.notif == 'granted') {
      push = n;
      _pushTimer?.cancel();
      _pushTimer = Timer(const Duration(seconds: 7), () {
        push = null;
        notifyListeners();
      });
    }
    _ext('→ ${o.name} 様へ通知：$title');
    for (final f in o.family) {
      if (f.joined && f.notify && (kind == 'リマインド' || kind == '予約')) _ext('　→ 家族共有：${f.name}さんにも通知');
    }
  }

  Tpl? _approved(String kind) {
    for (final t in s.tpls) {
      if (t.kind == kind && t.approved) return t;
    }
    return null;
  }

  String _fill(String body, Map<String, String> v) =>
      body.replaceAllMapped(RegExp(r'\{(.+?)\}'), (m) => v[m.group(1)] ?? m.group(0)!);

  // ---------- 会員登録・ログイン（モック：入力チェックのみ） ----------
  void setAuthView(String v) {
    authView = v;
    notifyListeners();
  }

  List<String> signup({required String name, required String email, required String pass, required String pass2, required bool agree}) {
    final em = email.trim().toLowerCase();
    final er = <String>[];
    if (name.trim().isEmpty) er.add('お名前を入力してください');
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(em)) {
      er.add('メールアドレスの形式が正しくありません');
    } else if (s.owners.values.any((o) => o.email == em && !o.deleted)) {
      er.add('このメールアドレスは登録済みです。ログインしてください');
    }
    if (pass.length < 8) {
      er.add('パスワードは8文字以上にしてください');
    } else if (pass != pass2) {
      er.add('確認用のパスワードが一致しません');
    }
    if (!agree) er.add('利用規約とプライバシーポリシーへの同意が必要です');
    if (er.isNotEmpty) return er;
    final id = _id('o');
    s.owners[id] = Owner(id: id, name: name.trim(), email: em, password: pass, app: true, consentVer: s.termsVer);
    s.session = id;
    tab = 0;
    chat.clear();
    _ext('新規会員登録：${name.trim()} 様');
    _commit();
    return er;
  }

  String? login(String email, String pass) {
    final em = email.trim().toLowerCase();
    Owner? x;
    for (final o in s.owners.values) {
      if (o.email == em && !o.deleted && o.app) x = o;
    }
    if (x == null || x.password != pass) return 'メールアドレスまたはパスワードが違います';
    s.session = x.id;
    tab = 0;
    draft = ResDraft();
    chat.clear();
    _commit();
    return null;
  }

  /// モック専用：上部バーからユーザーを切り替える（null でログアウト状態）
  List<Owner> get appUsers => s.owners.values.where((o) => o.app && !o.deleted).toList();
  void mockSwitch(String? ownerId) {
    s.session = ownerId;
    push = null;
    draft = ResDraft();
    tab = 0;
    authView = 'welcome';
    chat.clear();
    _commit();
    final o = ownerId == null ? null : s.owners[ownerId];
    toast(o == null ? 'ログアウト状態にしました（モック）' : '${o.name} さんに切り替えました（モック）');
  }

  void logout() {
    s.session = null;
    push = null;
    draft = ResDraft();
    tab = 0;
    authView = 'welcome';
    chat.clear();
    _commit();
    toast('ログアウトし、この端末の認証情報と表示データを消去しました');
  }

  void reconsent() {
    me?.consentVer = s.termsVer;
    _commit();
  }

  /// 通知の許可（モック：OSのダイアログに似せた確認を出す）
  void askNotif() {
    showOsDialog = true;
    notifyListeners();
  }

  void answerNotif(bool ok) {
    showOsDialog = false;
    me?.notif = ok ? 'granted' : 'denied';
    _commit();
    toast(ok ? '通知を許可しました' : '通知はオフです。お知らせ一覧で同じ内容を確認できます');
  }

  void setNotif(bool on) {
    if (on) {
      me?.notif = 'unset';
      showOsDialog = true;
      _commit();
    } else {
      me?.notif = 'denied';
      _commit();
    }
  }

  // ---------- アカウント削除（REQ-004） ----------
  void requestDelete() {
    final o = me;
    if (o == null) return;
    o.deleteAt = addDays(today, 30);
    _ext('${o.name} 様のアカウント削除申請を受付（期限 ${jd(o.deleteAt!)}）');
    _commit();
    toast('削除を申請しました');
  }

  void undoDelete() {
    me?.deleteAt = null;
    _commit();
  }

  void afterDeleted() {
    s.session = null;
    authView = 'welcome';
    _commit();
  }

  // ---------- 会員登録（QR・病院コード）（REQ-005） ----------
  void joinClinic(String c) {
    final o = me;
    if (o == null) {
      pendingJoin = c;
      notifyListeners();
      return;
    }
    if (o.isMember(c)) {
      toast('${clinics[c]}には登録済みです');
      return;
    }
    final no = '00${10 + _rnd.nextInt(89)}-${1000 + _rnd.nextInt(8999)}';
    o.members.add(Membership(clinic: c, no: no, at: today));
    _ext('${clinics[c]}：${o.name} 様がアプリで会員登録');
    _notify(o.id, title: clinics[c]!, body: '会員登録が完了しました。診察券がアプリに入りました。', kind: 'お知らせ');
    _commit();
  }

  /// カメラでQRを読み取る演出（モック：一定時間後に指定の病院として読み取る）
  Future<void> scanQr(String c) async {
    scanning = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    scanning = false;
    joinClinic(c);
  }

  String? codeJoin(String code) {
    final v = code.trim().toUpperCase();
    String? c;
    clinicCodes.forEach((k, x) {
      if (x == v) c = k;
    });
    if (c == null) return '病院コードが見つかりません';
    joinClinic(c!);
    return null;
  }

  // ---------- ペット（REQ-006） ----------
  String? addPet({required String name, required String sp, required String breed, required String? birth}) {
    if (name.trim().isEmpty) return '名前を入力してください';
    if (birth == null) return '生年月日を入力してください';
    if (birth.compareTo(today) > 0) return '生年月日に未来の日付は入力できません';
    s.pets.add(Pet(id: _id('p'), owner: s.session!, name: name.trim(), sp: sp, breed: breed.trim().isEmpty ? '未登録' : breed.trim(), birth: birth));
    _commit();
    return null;
  }

  // ---------- 予約（REQ-008 / 009） ----------
  void normalizeDraft() {
    final o = me;
    final d = draft;
    if (o == null || o.members.isEmpty) return;
    if (d.clinic == null || !o.isMember(d.clinic!)) d.clinic = o.members.first.clinic;
    if (d.pet == null || petOf(d.pet)?.owner != o.id) d.pet = myPets.isEmpty ? null : myPets.first.id;
    final types = typesFor(d.pet);
    if (d.menu == '予防' && !types.contains(d.detail)) d.detail = types.isEmpty ? null : types.first;
    if (d.date == null || d.date!.compareTo(today) <= 0 || isClosed(d.clinic!, d.date!)) {
      d.date = null;
      for (var i = 1; i <= 28; i++) {
        final x = addDays(today, i);
        if (!isClosed(d.clinic!, x)) {
          d.date = x;
          break;
        }
      }
    }
  }

  void updateDraft(void Function(ResDraft d) f) {
    f(draft);
    notifyListeners();
  }

  /// 戻り値：null=成功 / 'full'=満枠 / それ以外=エラーメッセージ
  String? book() {
    final o = me;
    final d = draft;
    if (o == null) return 'ログインしてください';
    if (d.pet == null) return 'ペットを登録してください';
    if (d.date == null) return '日付を選んでください';
    if (d.time == null) return '時間を選んでください';
    if (isClosed(d.clinic!, d.date!)) return '休診日です';
    if (isFull(d.clinic!, d.date!, d.time!, d.menu, exceptId: d.editId)) return 'full';
    final detail = d.menu == '診療' ? '' : (d.detail ?? '');
    if (d.editId != null) {
      final r = s.res.firstWhere((x) => x.id == d.editId);
      final old = Reservation(id: r.id, owner: r.owner, pet: r.pet, date: r.date, time: r.time, menu: r.menu, clinic: r.clinic);
      r
        ..clinic = d.clinic!
        ..date = d.date!
        ..time = d.time!
        ..menu = d.menu
        ..pet = d.pet
        ..detail = detail;
      if (old.date != r.date || old.time != r.time || old.menu != r.menu) _releaseSlot(old, '予約の変更');
      _notify(o.id, title: '予約を変更しました', body: '${clinics[r.clinic]} ${jd(r.date)} ${r.time} ${r.menu}', kind: '予約');
    } else {
      _addReservation(o.id, d.pet!, d.clinic!, d.menu, detail, d.date!, d.time!, d.fromNotice ? '通知から' : 'アプリ');
      // 多頭まとめ予約：同じ時間が埋まっていれば次の時間へ
      var ti = kTimes.indexOf(d.time!);
      for (final pid in d.extraPets.where((x) => x != d.pet)) {
        while (ti < kTimes.length && isFull(d.clinic!, d.date!, kTimes[ti], d.menu)) {
          ti++;
        }
        if (ti >= kTimes.length) {
          toast('${petOf(pid)?.name}ちゃんは同じ日に空きがなく、予約できませんでした');
          break;
        }
        final p = petOf(pid);
        var dt = detail;
        if (d.menu == '予防' && p != null && !(s.cyc[p.sp]?.containsKey(detail) ?? false)) dt = typesFor(pid).isEmpty ? '' : typesFor(pid).first;
        if (d.menu == 'トリミング') dt = p?.trimStyle ?? '';
        _addReservation(o.id, pid, d.clinic!, d.menu, dt, d.date!, kTimes[ti], '多頭まとめ予約');
      }
    }
    draft = ResDraft();
    _commit();
    return null;
  }

  void _addReservation(String owner, String pet, String clinic, String menu, String detail, String date, String time, String src) {
    final r = Reservation(id: _id('v'), owner: owner, pet: pet, date: date, time: time, menu: menu, detail: detail, clinic: clinic, src: src);
    s.res.add(r);
    _notify(owner,
        title: '予約が確定しました',
        body: '${clinics[clinic]} ${jd(date)} $time $menu${detail.isEmpty ? '' : '（$detail）'}・${petOf(pet)?.name ?? ''}',
        kind: '予約');
  }

  bool get alreadyWaiting => s.wait.any((w) =>
      w.owner == s.session && w.clinic == draft.clinic && w.date == draft.date && w.time == draft.time && w.menu == draft.menu);

  void joinWait() {
    final d = draft;
    s.wait.add(WaitEntry(id: _id('w'), owner: s.session!, clinic: d.clinic!, date: d.date!, time: d.time!, menu: d.menu, at: '$today ${nowHm()}'));
    _commit();
    toast('キャンセル待ちに登録しました。空きが出たら登録順にお知らせします');
  }

  void leaveWait(String id) {
    s.wait.removeWhere((w) => w.id == id);
    _commit();
  }

  /// 予約が空いたとき、同じ枠のキャンセル待ちへ登録順に通知（REQ-009-AC01）
  void _releaseSlot(Reservation r, String by) {
    final ws = s.wait.where((w) => w.clinic == r.clinic && w.date == r.date && w.time == r.time && w.menu == r.menu).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    for (var i = 0; i < ws.length; i++) {
      final w = ws[i];
      _notify(w.owner,
          title: '空きが出ました（${i + 1}番目のご案内）',
          body: '${clinics[w.clinic]} ${jd(w.date)} ${w.time} ${w.menu} に空きが出ました。先着順で予約できます。',
          kind: 'キャンセル待ち',
          link: ResLink(clinic: w.clinic, menu: w.menu, date: w.date, time: w.time));
    }
    if (ws.isNotEmpty) _ext('キャンセル待ち ${ws.length}名へ登録順に通知（$by）');
  }

  void cancelMine(String id) {
    final r = s.res.firstWhere((x) => x.id == id);
    r.status = '取消';
    _releaseSlot(r, '${me?.name ?? ''} 様が取消');
    _commit();
    toast('予約を取り消しました');
  }

  void startEdit(String id) {
    final r = s.res.firstWhere((x) => x.id == id);
    draft = ResDraft()
      ..clinic = r.clinic
      ..menu = r.menu
      ..pet = r.pet
      ..detail = r.detail.isEmpty ? null : r.detail
      ..date = r.date
      ..time = r.time
      ..editId = r.id;
    tab = 2;
    notifyListeners();
  }

  /// カレンダーに追加（モック：追加した旨を表示）
  void addToCalendar(Reservation r) => toast('カレンダーに「${jd(r.date)} ${r.time} ${r.menu}」を追加しました');

  /// 通知を開いたとき：該当メニューを選んだ状態で予約画面へ（REQ-007-AC02）
  void openNote(Note n) {
    n.read = true;
    if (push?.id == n.id) push = null;
    final l = n.link;
    if (n.go != null) {
      // 画面の遷移は UI 側（通知をタップした場所）で行う
    } else if (l != null) {
      draft = ResDraft()
        ..clinic = l.clinic
        ..menu = l.menu
        ..pet = l.pet ?? (myPets.isEmpty ? null : myPets.first.id)
        ..detail = l.detail
        ..date = l.date
        ..time = l.time
        ..fromNotice = true;
      tab = 2;
    } else {
      tab = 4;
    }
    _commit();
  }

  void readAll() {
    for (final n in myNotes) {
      n.read = true;
    }
    _commit();
  }

  void setTab(int i) {
    if (i == 2 && draft.editId == null && !draft.fromNotice) draft = ResDraft();
    if (i != 2) {
      draft.fromNotice = false;
      draft.editId = null;
    }
    tab = i;
    notifyListeners();
  }

  // ---------- AI相談（モック：本物のAIは呼び出さず、本物らしく応答する） ----------
  Future<void> sendChat(String text) async {
    final t = text.trim();
    final o = me;
    if (t.isEmpty || chatBusy || o == null) return;
    chat.add(ChatMsg.user(t));
    final a = ChatMsg.ai('考えています…')..thinking = true;
    chat.add(a);
    chatBusy = true;
    _stop = false;
    notifyListeners();
    await Future<void>.delayed(Duration(milliseconds: 700 + _rnd.nextInt(900)));
    final reply = MockAi(this).reply(t);
    a.thinking = false;
    a.text = '';
    for (var i = 0; i < reply.text.length && !_stop; i += 2) {
      a.text = reply.text.substring(0, min(i + 2, reply.text.length));
      notifyListeners();
      await Future<void>.delayed(const Duration(milliseconds: 22));
    }
    if (!_stop) a.text = reply.text;
    if (a.text.isEmpty) a.text = '（停止しました）';
    if (reply.prop != null && !_stop) chat.add(ChatMsg.ai('', prop: reply.prop));
    chatBusy = false;
    notifyListeners();
  }

  void stopChat() => _stop = true;

  void confirmProposal(Proposal p) {
    final o = me;
    if (o == null || p.done != null) return;
    if (isClosed(p.clinic, p.date) || isFull(p.clinic, p.date, p.time, p.menu)) {
      p.done = '直前に枠が埋まったため予約できませんでした。別の時間をお選びください。';
      notifyListeners();
      return;
    }
    _addReservation(o.id, p.pet, p.clinic, p.menu, p.detail, p.date, p.time, 'AI相談から');
    p.done = '予約が確定しました。「予約一覧」で確認・変更できます。';
    chat.add(ChatMsg.user('この内容で予約する'));
    _commit();
  }

  void rejectProposal(Proposal p) {
    p.done = '予約はしませんでした。';
    notifyListeners();
  }

  // ---------- シナリオ操作パネル（REQ-024） ----------
  ({String d, int n})? nextTrigger() {
    String? best;
    for (final r in s.recs) {
      final p = petOf(r.pet);
      if (p == null || !(s.owners[p.owner]?.app ?? false) || !isMember(p.owner, r.clinic)) continue;
      for (final dd in s.notifyDays) {
        final t = addDays(r.next, -dd);
        if (t.compareTo(today) > 0 && s.sent['${r.id}_${r.next}_$dd'] != true && (best == null || t.compareTo(best) < 0)) best = t;
      }
    }
    for (final p in myPets) {
      for (var k = 1; k <= 366; k++) {
        final d = addDays(today, k);
        if (d.substring(5) == p.birth.substring(5)) {
          if (best == null || d.compareTo(best) < 0) best = d;
          break;
        }
      }
    }
    return best == null ? null : (d: best, n: diffDays(today, best));
  }

  /// 日付の経過：予防リマインド（14日前・3日前）、予約の前日、削除申請の完了
  void advance(int n) {
    final from = today;
    final to = addDays(from, n);
    bool inRange(String t) => t.compareTo(from) > 0 && t.compareTo(to) <= 0;
    for (final r in s.recs.toList()) {
      final p = petOf(r.pet);
      if (p == null) continue;
      for (final dd in s.notifyDays) {
        final k = '${r.id}_${r.next}_$dd';
        if (inRange(addDays(r.next, -dd)) && s.sent[k] != true) {
          s.sent[k] = true;
          if (!isMember(p.owner, r.clinic)) continue;
          final t = _approved('リマインド');
          if (t == null) {
            _ext('承認済みのリマインドテンプレートがないため ${p.name} の通知を保留');
            continue;
          }
          _notify(p.owner,
              title: '${clinics[r.clinic]}｜予防のお知らせ（$dd日前）',
              body: _fill(t.body, {'ペット名': p.name, '予防': r.type, '予定日': jd(r.next)}),
              kind: 'リマインド',
              link: ResLink(clinic: r.clinic, menu: '予防', pet: p.id, detail: r.type, date: r.next));
        }
      }
    }
    for (final r in s.res.toList()) {
      final k = 'pre_${r.id}';
      if (r.status == '予約' && inRange(addDays(r.date, -1)) && s.sent[k] != true) {
        s.sent[k] = true;
        _notify(r.owner,
            title: '明日はご予約の日です',
            body: '${clinics[r.clinic]} ${jd(r.date)} ${r.time} ${r.menu}${r.detail.isEmpty ? '' : '（${r.detail}）'}。変更・取消はアプリからできます。',
            kind: '予約');
      }
    }
    for (final m in s.meds) {
      final due = addDays(m.last, m.every);
      final k = 'med_${m.id}_$due';
      if (inRange(due) && s.sent[k] != true) {
        s.sent[k] = true;
        final p = petOf(m.pet);
        if (p != null) _notify(p.owner, title: 'お薬の日です', body: '今日は${p.name}ちゃんの「${m.name}」を飲ませる日です。飲ませたらアプリで記録してください。', kind: 'リマインド');
      }
    }
    for (final p in s.pets) {
      final o = s.owners[p.owner];
      if (o == null || !o.app || o.deleted) continue;
      for (var k = 1; k <= diffDays(from, to); k++) {
        final d = addDays(from, k);
        if (d.substring(5) != p.birth.substring(5)) continue;
        final key = 'bd_${p.id}_$d';
        if (s.sent[key] == true) continue;
        s.sent[key] = true;
        final age = int.parse(d.substring(0, 4)) - int.parse(p.birth.substring(0, 4));
        s.coupons.add(Coupon(id: _id('cp'), owner: o.id, title: 'お誕生日おめでとう！おやつプレゼント', desc: '${p.name}ちゃんの$age歳のお誕生日のお祝いです。ご来院時に受付でお見せください。', until: addDays(d, 30), from: '誕生日'));
        _notify(o.id, title: '${p.name}ちゃん、$age歳のお誕生日おめでとう！', body: 'さくら動物病院からお祝いのクーポンをお届けしました。これからも元気に過ごせますように。', kind: 'お知らせ');
      }
    }
    s.today = to;
    for (final o in s.owners.values) {
      final da = o.deleteAt;
      if (da != null && !o.deleted && to.compareTo(da) >= 0) {
        final petIds = petsOf(o.id).map((p) => p.id).toSet();
        s.recs.removeWhere((r) => petIds.contains(r.pet));
        s.pets.removeWhere((p) => p.owner == o.id);
        s.res.removeWhere((r) => r.owner == o.id);
        s.wait.removeWhere((w) => w.owner == o.id);
        s.notes.removeWhere((x) => x.owner == o.id);
        o
          ..deleted = true
          ..members = []
          ..name = '（削除済み）';
        _ext('アカウント削除を完了し、登録メール宛に完了通知を送信');
      }
    }
    _commit();
    toast('日付を ${jd(to)} に進めました');
  }

  void evCancelOther() {
    bool hasWait(Reservation r) => s.wait.any((w) => w.date == r.date && w.time == r.time && w.menu == r.menu && w.clinic == r.clinic);
    final cands = s.res.where((x) => !(s.owners[x.owner]?.app ?? false) && x.status == '予約' && x.date.compareTo(today) > 0).toList()
      ..sort((a, b) => (hasWait(b) ? 1 : 0) - (hasWait(a) ? 1 : 0));
    if (cands.isEmpty) {
      toast('取り消せる予約がありません');
      return;
    }
    final r = cands.first;
    r.status = '取消';
    _ext('${ownerName(r.owner)} 様から電話で取消：${jd(r.date)} ${r.time} ${r.menu}');
    _releaseSlot(r, '${ownerName(r.owner)} 様が取消');
    _commit();
    toast('${jd(r.date)} ${r.time} ${r.menu} が空きました');
  }

  void evExternal() {
    final d = addDays(today, 1);
    String? t;
    for (final x in kTimes) {
      if (!isFull('c1', d, x, '診療')) {
        t = x;
        break;
      }
    }
    if (t == null) {
      toast('明日の診療枠が満枠です');
      return;
    }
    s.res.add(Reservation(id: _id('v'), owner: 'o-ichiro', pet: 'p-leo', date: d, time: t, menu: '診療', clinic: 'c1', src: '予約サービス'));
    _ext('予約サービスから受信 → ${jd(d)} $t 診療 を本院の枠に反映');
    _commit();
    toast('外部予約を枠に反映しました（予約画面の空き枠が減ります）');
  }

  void evTerms() {
    s.termsVer++;
    _ext('利用規約を第${s.termsVer}版に改訂');
    _commit();
    toast('規約を改訂しました。再同意を求めます');
  }

  void evBeacon() {
    final o = me;
    if (o == null || o.members.isEmpty) {
      toast('ログインして会員登録してから実行してください');
      return;
    }
    Reservation? r;
    for (final x in s.res) {
      if (x.owner == o.id && x.date == today && x.status == '予約') r = x;
    }
    _notify(o.id,
        title: clinics[o.members.first.clinic]!,
        body: r != null ? 'ご来院ありがとうございます。${r.time}のご予約を受付に伝えました。' : 'ご来院ありがとうございます。受付で診察券を表示してください。',
        kind: 'お知らせ');
    _ext('来店検知（ビーコン）→ 受付へ ${o.name} 様の来院を通知');
    _commit();
  }

  /// 受付が来院を登録（REQ-015）：予防の実施を記録し、周期から次回予定日を計算
// ---------- 利用者の声から：遅れのお知らせ／アプリ会計／病院とのメッセージ／文字の大きさ ----------
  int delayOf(String clinic) => s.delay[clinic] ?? 0;

  /// 病院が診察の遅れを更新し、本日予約・受付している飼い主に通知する
  int setDelay(String clinic, int min) {
    final before = delayOf(clinic);
    s.delay[clinic] = min;
    final tgt = <String>{
      ...s.res.where((r) => r.clinic == clinic && r.date == today && r.status == '予約').map((r) => r.owner),
      ...s.checkins.where((x) => x.clinic == clinic && x.date == today && x.status == '待ち').map((x) => x.owner),
    };
    for (final ow in tgt) {
      final r = s.res.where((x) => x.owner == ow && x.clinic == clinic && x.date == today && x.status == '予約').firstOrNull;
      _notify(ow,
          title: min > 0 ? '本日の診察が約$min分遅れています' : '診察の遅れが解消しました',
          body: min > 0
              ? '${clinics[clinic]}：${r == null ? '' : 'ご予約 ${r.time} の方は ${addMin(r.time, min)} ごろのご案内になる見込みです。'}ご来院の時間の目安にしてください。'
              : '${clinics[clinic]}：ほぼ予定どおりにご案内しています。',
          kind: 'お知らせ',
          go: 'checkin');
    }
    _ext('${clinics[clinic]}：診察の遅れを $before分 → $min分 に更新し、${tgt.length}人に通知');
    _commit();
    return tgt.length;
  }

  /// 自分に関係する本日の遅れ（分）。予約・受付がなければ 0
  int myDelay() {
    final o = me;
    if (o == null) return 0;
    final r = s.res.where((x) => x.owner == o.id && x.date == today && x.status == '予約').firstOrNull;
    final c = r?.clinic ?? myCheckin?.clinic;
    return c == null ? 0 : delayOf(c);
  }

  Reservation? get myTodayRes => s.res.where((x) => x.owner == s.session && x.date == today && x.status == '予約').firstOrNull;

  void evDelay() {
    final n = setDelay('c1', delayOf('c1') >= 30 ? 0 : 30);
    toast(delayOf('c1') > 0 ? '診察が約30分遅れ、$n人に通知しました' : '遅れが解消し、$n人に通知しました');
  }

  void _makeBill(Reservation r) {
    final items = <(String, int)>[
      r.menu == 'トリミング' ? ('トリミング', kPrice['トリミング']!) : ('診察料（再診）', kPrice['診察料（再診）']!),
      if (r.menu == '予防' && kPrice.containsKey(r.detail)) (r.detail, kPrice[r.detail]!),
    ];
    final b = Bill(
        id: _id('bl'), owner: r.owner, pet: r.pet ?? '', clinic: r.clinic, date: today, items: items,
        no: 'R-${today.replaceAll('-', '')}-${100 + Random().nextInt(900)}');
    s.bills.add(b);
    _notify(r.owner,
        title: 'お会計のご案内 ${yen(b.total)}', body: 'アプリでお支払いいただくと、会計を待たずにお帰りいただけます。明細はアプリで確認できます。', kind: 'お知らせ', go: 'bills');
  }

  List<Bill> get myBills => s.bills.where((b) => b.owner == s.session).toList()..sort((a, b) => b.date.compareTo(a.date));
  Bill? get unpaidBill => myBills.where((b) => b.status == '未払い').firstOrNull;

  void payBill(Bill b) {
    if (b.status != '未払い') return;
    b
      ..status = '支払済'
      ..paidBy = 'アプリ'
      ..paidAt = '$today ${nowHm()}';
    _ext('${clinics[b.clinic]}：${s.owners[b.owner]?.name} 様がアプリで会計 ${yen(b.total)}（モック決済）');
    toast('${yen(b.total)} を支払いました（モック）。会計を待たずにお帰りいただけます');
    _commit();
  }

  void payDesk(Bill b) {
    b.status = '窓口';
    _ext('${clinics[b.clinic]}：${s.owners[b.owner]?.name} 様は窓口で会計');
    toast('窓口でのお支払いにしました');
    _commit();
  }

  List<Msg> get myMsgs => s.msgs.where((m) => m.owner == s.session).toList()..sort((a, b) => a.at.compareTo(b.at));
  int get unreadMsgs => myMsgs.where((m) => m.from == 'clinic' && !m.read).length;

  void readMsgs() {
    var ch = false;
    for (final m in myMsgs) {
      if (m.from == 'clinic' && !m.read) {
        m.read = true;
        ch = true;
      }
    }
    if (ch) _commit();
  }

  String? sendMsg(String text, {String? photo}) {
    final o = me;
    final cl = o?.members.firstOrNull?.clinic;
    if (o == null || cl == null) return '病院の会員登録をすると送れます';
    if (text.trim().isEmpty && photo == null) return 'メッセージを入力してください';
    s.msgs.add(Msg(id: _id('m'), owner: o.id, clinic: cl, from: 'owner', text: text.trim(), at: '$today ${nowHm()}', photo: photo, read: true));
    _ext('${clinics[cl]}：${o.name} 様からメッセージ');
    toast('病院に送信しました。診療時間内に返信があります');
    _commit();
    return null;
  }

  static const replyTpl = [
    'ご連絡ありがとうございます。いただいた内容を獣医師に確認しました。様子が変わらなければ、次回のご予約時に診察しますのでご安心ください。',
    '写真を拝見しました。急ぎの状態ではなさそうです。気になる場合はアプリから診療のご予約をお取りください。',
  ];

  /// 病院がメッセージに返信する（パネル）
  void evReply() {
    final pend = s.msgs.where((m) => m.from == 'owner' && !m.answered).toList();
    if (pend.isEmpty) {
      toast('未返信のメッセージはありません（アプリから送ってください）');
      return;
    }
    final m = pend.last;
    final text = m.photo != null ? replyTpl[1] : replyTpl[0];
    for (final x in pend.where((x) => x.owner == m.owner)) {
      x.answered = true;
    }
    s.msgs.add(Msg(id: _id('m'), owner: m.owner, clinic: m.clinic, from: 'clinic', text: text, at: '$today ${nowHm()}', by: '受付 森'));
    _notify(m.owner, title: '${clinics[m.clinic]}からメッセージ', body: text.length > 60 ? '${text.substring(0, 60)}…' : text, kind: 'お知らせ', go: 'msg');
    toast('病院から返信しました');
    _commit();
  }

  void setFontScale(double v) {
    s.fontScale = v;
    _commit();
  }

  void evVisit() {
    Reservation? r;
    for (final x in s.res) {
      if (x.owner == s.session && x.date == today && x.status == '予約') r = x;
    }
    if (r == null) {
      toast('今日のあなたの予約がありません（予約して日付を進めてください）');
      return;
    }
    r.status = '来院';
    for (final c in s.checkins) {
      if (c.owner == r.owner && c.date == today) c.status = '完了';
    }
    _addStamp(r.owner);
    _makeBill(r);
    if (s.owners[r.owner]?.app ?? false) {
      s.surveys.add(Survey(id: _id('sv'), owner: r.owner, res: r.id, clinic: r.clinic, date: today));
      _notify(r.owner, title: '本日のご来院はいかがでしたか？', body: '1分で終わるアンケートにご協力ください。今後の改善に役立てます。', kind: 'お知らせ');
    }
    final p = petOf(r.pet);
    if (r.menu == '予防' && p != null && r.detail.isNotEmpty && (s.cyc[p.sp]?.containsKey(r.detail) ?? false)) {
      final cyc = s.cyc[p.sp]![r.detail]!;
      final nx = addDays(today, cyc);
      Rec? ex;
      for (final x in s.recs) {
        if (x.pet == p.id && x.type == r.detail) ex = x;
      }
      if (ex != null) {
        ex
          ..date = today
          ..next = nx
          ..clinic = r.clinic;
      } else {
        s.recs.add(Rec(id: _id('r'), pet: p.id, type: r.detail, date: today, next: nx, clinic: r.clinic));
      }
      _ext('受付が来院登録：${p.name} ${r.detail} 実施 → 次回 ${jd(nx)}（周期$cyc日）');
      toast('来院を登録しました。健康手帳の次回予定日が ${jd(nx)} に更新されました');
    } else {
      _ext('受付が来院登録：${r.time} ${r.menu}');
      toast('来院を登録しました');
    }
    _commit();
  }

  void evApprove() {
    final t = s.tpls.firstWhere((t) => t.id == 't2');
    t.approved = !t.approved;
    _ext('院長がテンプレート「${t.name}」を${t.approved ? '承認' : '承認取消'}');
    _commit();
  }

  void evNews() {
    final t = s.tpls.firstWhere((t) => t.id == 't2');
    if (!t.approved) {
      toast('承認されていないテンプレートは配信できません（REQ-017）');
      _ext('配信を拒否：テンプレート「${t.name}」は承認待ち');
      _commit();
      return;
    }
    var cnt = 0;
    for (final o in s.owners.values.toList()) {
      if (o.deleted || !o.isMember('c1')) continue;
      cnt++;
      _notify(o.id, title: '${clinics['c1']}｜${t.name}', body: t.body, kind: 'お知らせ');
    }
    _ext('病院がお知らせ「${t.name}」を配信（対象 $cnt名）');
    _commit();
  }

  void evClose() {
    Reservation? r;
    for (final x in myUpcomingRes()) {
      if (x.date.compareTo(today) > 0) {
        r = x;
        break;
      }
    }
    if (r == null) {
      toast('明日以降のあなたの予約がありません');
      return;
    }
    s.closed[r.clinic] = [...?s.closed[r.clinic], r.date]..sort();
    _notify(r.owner,
        title: '${clinics[r.clinic]}｜休診のご連絡',
        body: '${jd(r.date)}は休診となりました。ご予約（${r.time} ${r.menu}）の変更をお願いします。',
        kind: 'お知らせ',
        link: ResLink(clinic: r.clinic, menu: r.menu, pet: r.pet, detail: r.detail.isEmpty ? null : r.detail));
    _ext('受付が ${jd(r.date)} を休診に設定 → 既存予約の飼い主へ連絡');
    _commit();
  }

  void reset(String sc) {
    final fb = s.fb;
    final fs = s.fontScale;
    s = seed(sc);
    s.fb = fb;
    s.fontScale = fs;
    push = null;
    draft = ResDraft();
    chat.clear();
    authView = 'welcome';
    tab = sc == 'C' ? 2 : 0;
    if (sc == 'C') {
      draft
        ..clinic = 'c1'
        ..menu = '予防'
        ..pet = 'p-komugi'
        ..detail = '混合ワクチン'
        ..date = addDays(today, 3);
    }
    _commit();
    toast('シナリオ$scの初期データに戻しました');
  }

  // ---------- 体調日記 ----------
  List<DiaryEntry> diaryOf(String pet) => s.diary.where((d) => d.pet == pet).toList()..sort((a, b) => a.date.compareTo(b.date));
  DiaryEntry? diaryOn(String pet, String date) {
    for (final d in s.diary) {
      if (d.pet == pet && d.date == date) return d;
    }
    return null;
  }

  void saveDiary(String pet, int appetite, int energy, int stool, String note) {
    s.diary.removeWhere((d) => d.pet == pet && d.date == today);
    s.diary.add(DiaryEntry(id: _id('dy'), pet: pet, date: today, appetite: appetite, energy: energy, stool: stool, note: note.trim()));
    _commit();
    toast('今日の体調を記録しました');
  }

  /// 直近7日で気になる記録（問診票に添付する文）
  String diarySummary(String? pet) {
    if (pet == null) return '';
    const lv = ['悪い', 'ふつう', 'よい'];
    final from = addDays(today, -7);
    final ds = diaryOf(pet).where((d) => d.date.compareTo(from) >= 0 && (d.concern || d.note.isNotEmpty || d.stool == 1 || d.appetite == 1 || d.energy == 1)).toList();
    return ds.map((d) => '${jd(d.date)} 食欲${lv[d.appetite]}・元気${lv[d.energy]}・うんち${lv[d.stool]}${d.note.isEmpty ? '' : '（${d.note}）'}').join('\n');
  }

  // ---------- 年齢別の健診案内 ----------
  double ageYears(Pet p) => diffDays(p.birth, today) / 365.25;

  /// 健診のおすすめ（null=当面なし）
  ({String title, String body})? healthAdvice(Pet p) {
    final age = ageYears(p);
    final senior = age >= 7;
    Rec? last;
    for (final r in s.recs) {
      if (r.pet == p.id && r.type == '健康診断') last = r;
    }
    final interval = senior ? 180 : 365;
    final due = last == null || diffDays(last.date, today) >= interval - 30;
    if (!due) return null;
    return senior
        ? (title: '${p.name}ちゃんはシニア期（${age.floor()}歳）です', body: '7歳を過ぎたら半年に1回の健康診断がおすすめです。血液検査で、見た目ではわからない変化を早めに確認できます。')
        : (title: '${p.name}ちゃんの年1回の健康診断', body: '${age.floor()}歳の今のうちに、年1回の健康診断で元気なときの数値を残しておくと安心です。');
  }

  /// ホームのヒーローカードから、次の予防の予約画面を開く
  void startPrevention(Pet p, String type) {
    draft = ResDraft()
      ..menu = '予防'
      ..pet = p.id
      ..detail = type;
    tab = 2;
    notifyListeners();
  }

  void startHealthCheck(Pet p) {
    draft = ResDraft()
      ..menu = '予防'
      ..pet = p.id
      ..detail = '健康診断';
    tab = 2;
    notifyListeners();
  }

  // ---------- トリミングカルテ ----------
  List<Reservation> trimHistory(String pet) =>
      s.res.where((r) => r.pet == pet && r.menu == 'トリミング' && r.status == '来院').toList()..sort((a, b) => b.date.compareTo(a.date));

  void saveTrim(String pet, String style, String note) {
    final p = petOf(pet);
    if (p == null) return;
    p.trimStyle = style.trim();
    p.trimNote = note.trim();
    _commit();
    toast('トリミングカルテを保存しました');
  }

  void rebookTrim(String pet) {
    final p = petOf(pet);
    draft = ResDraft()
      ..menu = 'トリミング'
      ..pet = pet
      ..detail = p?.trimStyle;
    tab = 2;
    notifyListeners();
  }

  // ---------- 来院後アンケート ----------
  Survey? get pendingSurvey {
    for (final x in s.surveys.reversed) {
      if (x.owner == s.session && !x.answered) return x;
    }
    return null;
  }

  void answerSurvey(Survey x, int score, String tags, String comment) {
    x
      ..score = score
      ..tags = tags
      ..comment = comment.trim();
    _ext('${ownerName(x.owner)} 様がアンケートに回答（$score点）');
    _commit();
    toast('ご回答ありがとうございました');
  }

  void skipSurvey(Survey x) {
    s.surveys.remove(x);
    _commit();
  }

  // ---------- 差別化：年間予防プランとまとめて予約 ----------
  /// 今後1年間の予防予定（周期から自動で展開）
  List<({String pet, String type, String date, String clinic, bool booked})> planItems() {
    final o = me;
    if (o == null) return [];
    final end = addDays(today, 365);
    final out = <({String pet, String type, String date, String clinic, bool booked})>[];
    for (final r in s.recs) {
      final p = petOf(r.pet);
      if (p == null || p.owner != o.id) continue;
      final cyc = s.cyc[p.sp]?[r.type] ?? 365;
      var d = r.next;
      var guard = 0;
      while (d.compareTo(end) <= 0 && guard++ < 24) {
        final dd = d;
        final booked = s.res.any((x) => x.pet == p.id && x.detail == r.type && x.status == '予約' && diffDays(dd, x.date).abs() <= 14);
        out.add((pet: p.id, type: r.type, date: d, clinic: r.clinic, booked: booked));
        d = addDays(d, cyc);
      }
    }
    out.sort((a, b) => a.date.compareTo(b.date));
    return out;
  }

  /// まだ予約していない直近の予防を、予定日以降で一番近い空き枠にまとめて予約する
  List<String> bulkBook({int count = 3, String prefer = '10:00'}) {
    final o = me;
    if (o == null) return [];
    final done = <String>[];
    final todo = planItems().where((x) => !x.booked && x.date.compareTo(addDays(today, 120)) <= 0).take(count).toList();
    for (final it in todo) {
      final clinic = o.isMember(it.clinic) ? it.clinic : (o.members.isEmpty ? null : o.members.first.clinic);
      if (clinic == null) continue;
      var d = it.date.compareTo(today) <= 0 ? addDays(today, 1) : it.date;
      String? slot;
      for (var k = 0; k < 14 && slot == null; k++, d = addDays(d, 1)) {
        if (isClosed(clinic, d)) continue;
        final times = [prefer, ...kTimes.where((t) => t != prefer)];
        for (final t in times) {
          if (!isFull(clinic, d, t, '予防')) {
            slot = t;
            break;
          }
        }
        if (slot != null) {
          _addReservation(o.id, it.pet, clinic, '予防', it.type, d, slot, '予防プラン');
          done.add('${jd(d)} $slot ${petOf(it.pet)?.name}・${it.type}');
        }
      }
    }
    if (done.isNotEmpty) _ext('${o.name} 様が予防プランから ${done.length}件をまとめて予約');
    _commit();
    return done;
  }

  // ---------- 差別化：おうちのお薬リマインダー ----------
  List<Med> get myMeds => s.meds.where((m) => petOf(m.pet)?.owner == s.session).toList();
  String medDue(Med m) => addDays(m.last, m.every);

  void giveMed(Med m) {
    m.last = today;
    if (m.stock > 0) m.stock--;
    _ext('${me?.name ?? ''} 様が「${m.name}」を飲ませた記録（残り${m.stock}回）');
    if (m.stock <= 1) {
      _notify(petOf(m.pet)!.owner,
          title: 'お薬が残り少なくなりました',
          body: '${petOf(m.pet)?.name}ちゃんの「${m.name}」は残り${m.stock}回です。処方のご予約はこちらから。',
          kind: 'リマインド',
          link: ResLink(clinic: me?.members.isEmpty ?? true ? 'c1' : me!.members.first.clinic, menu: '予防', pet: m.pet));
    }
    _commit();
    toast('飲ませた記録をつけました');
  }

  // ---------- 差別化：家族共有 ----------
  String? addFamily(String name, String email) {
    final o = me;
    if (o == null) return 'ログインしてください';
    final em = email.trim().toLowerCase();
    if (name.trim().isEmpty) return '名前を入力してください';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(em)) return 'メールアドレスの形式が正しくありません';
    if (o.family.any((f) => f.email == em)) return '招待済みです';
    o.family.add(FamilyMember(name: name.trim(), email: em));
    _ext('${o.name} 様が家族（${name.trim()}）を招待：招待メールを送信');
    _commit();
    toast('招待を送りました');
    return null;
  }

  void removeFamily(FamilyMember f) {
    me?.family.remove(f);
    _commit();
  }

  void toggleFamilyNotify(FamilyMember f) {
    f.notify = !f.notify;
    _commit();
  }

  /// （モック）招待した家族が参加した
  void evFamilyJoin() {
    final o = me;
    FamilyMember? f;
    for (final x in o?.family ?? <FamilyMember>[]) {
      if (!x.joined) f = x;
    }
    if (o == null || f == null) {
      toast('参加待ちの家族がいません（設定 → 家族共有で招待してください）');
      return;
    }
    f.joined = true;
    _notify(o.id, title: '家族が参加しました', body: '${f.name}さんが家族共有に参加しました。予防のお知らせが届くようになります。', kind: 'お知らせ');
    _commit();
  }

  // ---------- 差別化：混雑予報 ----------
  /// 0.0（空き）〜1.0（混雑）。曜日・時間帯の傾向（模擬）と実際の予約数から出す
  double crowd(String clinic, String date, String time) {
    const base = {
      '09:00': .55, '09:30': .7, '10:00': .75, '10:30': .6, '11:00': .45, '11:30': .35,
      '16:00': .4, '16:30': .5, '17:00': .7, '17:30': .8, '18:00': .75, '18:30': .55,
    };
    final wd = weekdayOf(date);
    final weekend = wd == 6 ? .2 : (wd == 1 ? .1 : 0.0);
    final cap = kMenus.map((m) => capOf(clinic, m)).fold<int>(0, (a, b) => a + b);
    final usedAll = kMenus.map((m) => used(clinic, date, time, m)).fold<int>(0, (a, b) => a + b);
    final real = cap == 0 ? 1.0 : usedAll / cap;
    return min(1.0, (base[time] ?? .5) * .6 + real * .5 + weekend);
  }

  static String crowdLabel(double v) => v >= .75 ? '混雑' : v >= .5 ? 'やや混' : '空き';

  // ---------- 差別化：迷子・災害カード ----------
  void updatePetCard(String petId, String features, String chip) {
    final p = petOf(petId);
    if (p == null) return;
    p.features = features.trim();
    p.chip = chip.trim();
    _commit();
    toast('迷子・災害カードを更新しました');
  }

  // ---------- 差別化：予防フォロー（病院側） ----------
  /// 予定日を過ぎた／7日以内なのに予約がない予防
  List<({Rec rec, Owner owner, int days})> followTargets() {
    final out = <({Rec rec, Owner owner, int days})>[];
    for (final r in s.recs) {
      final p = petOf(r.pet);
      final o = p == null ? null : s.owners[p.owner];
      if (p == null || o == null || o.deleted) continue;
      final d = diffDays(today, r.next);
      if (d > 7) continue;
      final booked = s.res.any((x) => x.pet == p.id && x.status == '予約' && x.date.compareTo(today) >= 0 && (x.detail == r.type || x.menu == '予防'));
      if (!booked) out.add((rec: r, owner: o, days: d));
    }
    out.sort((a, b) => a.days.compareTo(b.days));
    return out;
  }

  void evFollow() {
    final ts = followTargets();
    var n = 0;
    for (final t in ts) {
      final p = petOf(t.rec.pet)!;
      n++;
      _notify(t.owner.id,
          title: t.days < 0 ? '予防の予定日を過ぎています' : '予防の予定日が近づいています',
          body: '${p.name}ちゃんの${t.rec.type}（予定日 ${jd(t.rec.next)}）のご予約がまだのようです。アプリから空いている日時を選べます。',
          kind: 'リマインド',
          link: ResLink(clinic: t.rec.clinic, menu: '予防', pet: p.id, detail: t.rec.type));
    }
    _ext('病院が予防フォローを送信（対象 $n件）');
    _commit();
    toast(n == 0 ? 'フォローが必要な飼い主はいません' : '予防フォローを $n 件送りました');
  }

  // ---------- 受付・順番待ち ----------
  Checkin? get myCheckin {
    for (final c in s.checkins) {
      if (c.owner == s.session && c.date == today && c.status != '完了') return c;
    }
    return null;
  }

  int aheadOf(Checkin c) =>
      s.checkins.where((x) => x.clinic == c.clinic && x.date == today && x.status == '待ち' && x.no < c.no).length;
  bool inExam(String clinic) => s.checkins.any((x) => x.clinic == clinic && x.date == today && x.status == '診察中');
  int waitMinutes(Checkin c) => (aheadOf(c) + (inExam(c.clinic) ? 1 : 0)) * 12;

  /// 受付する（予約があればその内容、なければ当日受付）
  String? checkIn({required String clinic, required String? pet, required String menu, String place = '待合室'}) {
    final o = me;
    if (o == null) return 'ログインしてください';
    if (myCheckin != null) return '本日は受付済みです';
    if (isClosed(clinic, today)) return '本日は休診日です';
    final nos = s.checkins.where((x) => x.clinic == clinic && x.date == today).map((x) => x.no);
    final no = (nos.isEmpty ? 0 : nos.reduce(max)) + 1;
    final cat = petOf(pet ?? '')?.sp == '猫';
    final c = Checkin(
        id: _id('ck'), owner: o.id, pet: pet, clinic: clinic, date: today, no: no, menu: menu,
        place: kPlaces.contains(place) && (place != '猫用の静かなエリア' || cat) ? place : '待合室');
    s.checkins.add(c);
    _ext('${clinics[clinic]}：${o.name} 様がアプリで受付（受付番号 $no）');
    toast('受付しました。受付番号は $no 番です');
    _commit();
    return null;
  }

  void cancelCheckin() {
    final c = myCheckin;
    if (c == null) return;
    s.checkins.remove(c);
    _ext('受付番号 ${c.no} 番の受付を取り消し');
    _commit();
  }

  /// 受付が次の方を呼び出す（パネル）
  void evCallNext() {
    final c0 = myCheckin;
    final clinic = c0?.clinic ?? 'c1';
    for (final x in s.checkins) {
      if (x.clinic == clinic && x.date == today && x.status == '診察中') x.status = '完了';
    }
    final waiting = s.checkins.where((x) => x.clinic == clinic && x.date == today && x.status == '待ち').toList()
      ..sort((a, b) => a.no.compareTo(b.no));
    if (waiting.isEmpty) {
      toast('待っている方はいません');
      _commit();
      return;
    }
    final next = waiting.first;
    next.status = '診察中';
    _ext('受付が ${next.no} 番（${ownerName(next.owner)} 様）を呼び出し');
    if (next.owner == s.session) {
      _notify(next.owner, title: '順番になりました', body: '受付番号 ${next.no} 番の方、診察室へお入りください。', kind: 'お知らせ');
    } else if (c0 != null && c0.status == '待ち' && aheadOf(c0) == 0) {
      _notify(c0.owner, title: 'まもなく順番です', body: '受付番号 ${c0.no} 番の方、次にお呼びします。院内でお待ちください。', kind: 'お知らせ');
    }
    _commit();
  }

  // ---------- Web問診票 ----------
  void saveQuestionnaire(String resId, Map<String, String> q) {
    final r = s.res.firstWhere((x) => x.id == resId);
    r.q = {...q, 'done': '1'};
    _ext('${ownerName(r.owner)} 様が ${jd(r.date)} ${r.time} の問診票を送信');
    _commit();
    toast('問診票を送信しました。受付で確認します');
  }

  // ---------- 体重 ----------
  List<Weight> weightsOf(String pet) => s.weights.where((w) => w.pet == pet).toList()..sort((a, b) => a.date.compareTo(b.date));

  String? addWeight(String pet, String date, String kgText) {
    final kg = double.tryParse(kgText.replaceAll('kg', '').trim());
    if (kg == null || kg <= 0 || kg > 120) return '体重は 0.1〜120 kg の数字で入力してください';
    if (date.compareTo(today) > 0) return '未来の日付は入力できません';
    s.weights.add(Weight(id: _id('wt'), pet: pet, date: date, kg: kg));
    _commit();
    return null;
  }

  void deleteWeight(String id) {
    s.weights.removeWhere((w) => w.id == id);
    _commit();
  }

  // ---------- スタンプ・クーポン ----------
  List<Coupon> get myCoupons => s.coupons.where((c) => c.owner == s.session).toList().reversed.toList();

  void _addStamp(String owner) {
    final o = s.owners[owner];
    if (o == null || !o.app) return;
    o.stamps++;
    if (o.stamps >= kStampGoal) {
      o.stamps = 0;
      s.coupons.add(Coupon(id: _id('cp'), owner: owner, title: 'トリミング500円引き', desc: 'スタンプが${kStampGoal}個たまりました。次回のトリミングで使えます。', until: addDays(today, 90), from: 'スタンプ'));
      _notify(owner, title: 'スタンプがたまりました', body: 'クーポン「トリミング500円引き」をお届けしました。', kind: 'お知らせ');
    }
  }

  void useCoupon(Coupon c) {
    c.used = true;
    _ext('クーポン「${c.title}」を使用（${ownerName(c.owner)} 様）');
    _commit();
    toast('クーポンを使用しました');
  }

  void evCoupon() {
    var n = 0;
    for (final o in s.owners.values.toList()) {
      if (o.deleted || !o.app || !o.isMember('c1')) continue;
      n++;
      s.coupons.add(Coupon(id: _id('cp'), owner: o.id, title: 'ノミ・ダニ予防薬 10%オフ', desc: '春の予防キャンペーン。受付でこの画面を見せてください。', until: addDays(today, 30)));
      _notify(o.id, title: '${clinics['c1']}｜クーポンが届きました', body: 'ノミ・ダニ予防薬 10%オフのクーポンをお届けしました。', kind: 'お知らせ');
    }
    _ext('病院がクーポンを配信（アプリ会員 $n名）');
    _commit();
  }

  // ---------- フィードバック（REQ-025） ----------
  void addFeedback({required String screen, required String device, required String kind, required String text, Uint8List? shot}) {
    final n = DateTime.now();
    final at = '${n.year}/${n.month}/${n.day} ${nowHm()}（模擬日付 $today）';
    s.fb.insert(0, FeedbackItem(screen: screen, device: device, at: at, kind: kind, text: text, shot: shot));
    _commit();
    toast('指摘を送信しました');
  }

  String feedbackCsv() {
    String q(String x) => '"${x.replaceAll('"', '""')}"';
    return ['画面ID,種類,内容,日時,端末,画像', ...s.fb.map((f) => [f.screen, f.kind, f.text, f.at, f.device, (f.hasShot || f.shot != null) ? 'あり' : ''].map(q).join(','))].join('\n');
  }

  @override
  void dispose() {
    _pushTimer?.cancel();
    _toasts.close();
    super.dispose();
  }
}

/// 画面からストアを参照する
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child}) : super(notifier: store);
  static AppStore of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
  static AppStore read(BuildContext c) => c.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
