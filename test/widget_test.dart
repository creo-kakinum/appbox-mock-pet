import 'package:flutter_test/flutter_test.dart';
import 'package:vet_member_app/data/data_source.dart';
import 'package:vet_member_app/data/store.dart';

class MemoryDataSource implements DataSource {
  Map<String, dynamic>? j;
  @override
  Future<Map<String, dynamic>?> load() async => j;
  @override
  Future<void> save(Map<String, dynamic> json) async => j = json;
  @override
  Future<void> clear() async => j = null;
}

Future<AppStore> _store() async {
  final st = AppStore(MemoryDataSource());
  await st.init();
  st.reset('B');
  return st;
}

void main() {
  test('REQ-VET-007-AC01：予定日の14日前になると通知が届く', () async {
    final st = await _store();
    final before = st.myNotes.length;
    final t = st.nextTrigger()!;
    st.advance(t.n);
    expect(st.myNotes.length, greaterThan(before));
    expect(st.myNotes.first.kind, 'リマインド');
    expect(st.myNotes.first.link, isNotNull);
  });

  test('REQ-VET-008：予約を確定すると確認通知が届く', () async {
    final st = await _store();
    st.normalizeDraft();
    st.draft.time = '09:00';
    expect(st.book(), isNull);
    expect(st.myNotes.first.title, '予約が確定しました');
  });

  test('REQ-VET-009：取消時にキャンセル待ちへ登録順に通知', () async {
    final st = await _store();
    st.reset('C');
    st.s.session = 'o-demo';
    st.draft.time = '10:00';
    expect(st.book(), 'full');
    st.joinWait();
    st.evCancelOther();
    expect(st.myNotes.first.kind, 'キャンセル待ち');
    expect(st.myNotes.first.title, contains('2番目'));
  });

  test('会員登録とログイン（モック）', () async {
    final st = await _store();
    st.logout();
    expect(st.login('demo@example.com', 'x'), isNotNull);
    final er = st.signup(name: '試験 一子', email: 't1@example.com', pass: 'abcdefgh', pass2: 'abcdefgh', agree: true);
    expect(er, isEmpty);
    expect(st.me?.email, 't1@example.com');
  });

  test('AI相談（模擬）：予約の依頼で確認カードが出る', () async {
    final st = await _store();
    final r = st.sendChat('来週の土曜に こむぎ のワクチンの予約を取りたい');
    await r;
    expect(st.chat.any((m) => m.prop != null), isTrue);
  });

  test('受付・順番待ち：受付すると番号が出て、呼び出しで順番が進む', () async {
    final st = await _store();
    st.s.checkins.removeWhere((c) => c.owner == 'o-demo');
    st.s.closedWd['c1'] = []; // 実行日が定休日でもテストできるように
    st.s.closed['c1'] = [];
    expect(st.checkIn(clinic: 'c1', pet: 'p-komugi', menu: '診療'), isNull);
    final c = st.myCheckin!;
    expect(c.no, 4);
    expect(st.aheadOf(c), 2);
    st.evCallNext();
    expect(st.aheadOf(c), 1);
    st.evCallNext();
    expect(st.myNotes.first.title, 'まもなく順番です');
    st.evCallNext();
    expect(st.myCheckin!.status, '診察中');
    expect(st.myNotes.first.title, '順番になりました');
  });

  test('スタンプが5個でクーポンが届く', () async {
    final st = await _store();
    final before = st.myCoupons.length;
    st.me!.stamps = 4;
    st.evVisit();
    expect(st.me!.stamps, 0);
    expect(st.myCoupons.length, before + 1);
  });

  test('問診票と体重の記録', () async {
    final st = await _store();
    final r = st.myUpcomingRes().first;
    st.saveQuestionnaire(r.id, {'condition': 'いつも通り'});
    expect(st.s.res.firstWhere((x) => x.id == r.id).q['done'], '1');
    expect(st.addWeight('p-komugi', st.today, 'abc'), isNotNull);
    expect(st.addWeight('p-komugi', st.today, '4.0'), isNull);
    expect(st.weightsOf('p-komugi').last.kg, 4.0);
  });

  test('差別化：予防プランとまとめて予約', () async {
    final st = await _store();
    final before = st.s.res.length;
    expect(st.planItems(), isNotEmpty);
    final done = st.bulkBook(count: 3);
    expect(done, isNotEmpty);
    expect(st.s.res.length, before + done.length);
  });

  test('差別化：お薬・家族共有・予防フォロー', () async {
    final st = await _store();
    final m = st.myMeds.first;
    final stock = m.stock;
    st.giveMed(m);
    expect(m.stock, stock - 1);
    expect(st.addFamily('家族', 'fam@example.com'), isNull);
    expect(st.addFamily('家族', 'fam@example.com'), isNotNull);
    st.advance(10);
    st.evFollow();
    expect(st.crowd('c1', st.today, '10:00'), inInclusiveRange(0.0, 1.0));
  });

  test('追加機能：体調日記・健診案内・多頭予約・アンケート・誕生日', () async {
    final st = await _store();
    st.saveDiary('p-komugi', 0, 1, 2, '少し残した');
    expect(st.diarySummary('p-komugi'), contains('少し残した'));
    expect(st.healthAdvice(st.petOf('p-mike')!)!.title, contains('シニア'));
    st.normalizeDraft();
    st.draft
      ..menu = '診療'
      ..time = '16:00'
      ..extraPets = {'p-mike'};
    final before = st.s.res.length;
    expect(st.book(), isNull);
    expect(st.s.res.length, before + 2);
    st.evVisit();
    expect(st.pendingSurvey, isNotNull);
    st.answerSurvey(st.pendingSurvey!, 9, 'スタッフが親切', '');
    expect(st.pendingSurvey, isNull);
    final cp = st.myCoupons.length;
    st.advance(6);
    expect(st.myCoupons.length, greaterThan(cp));
  });

  test('利用者の声：遅れのお知らせ・アプリ会計・メッセージ・待つ場所・文字の大きさ', () async {
    final st = await _store();
    st.s.closedWd.updateAll((k, v) => <int>[]);
    st.s.closed.updateAll((k, v) => <String>[]);
    // 遅れのお知らせ：本日予約している自分に通知が届く
    final n0 = st.myNotes.length;
    st.evDelay();
    expect(st.delayOf('c1'), 30);
    expect(st.myDelay(), 30);
    expect(st.myNotes.length, greaterThan(n0));
    expect(st.myNotes.first.go, 'checkin');
    st.evDelay();
    expect(st.delayOf('c1'), 0);
    // 待つ場所：猫は猫用エリアを選べる
    expect(st.checkIn(clinic: 'c1', pet: 'p-mike', menu: '予防', place: '猫用の静かなエリア'), isNull);
    expect(st.myCheckin!.place, '猫用の静かなエリア');
    // アプリ会計：来院登録で明細が届き、アプリで支払える
    st.evVisit();
    final b = st.unpaidBill!;
    expect(b.total, greaterThan(0));
    expect(st.myNotes.any((n) => n.go == 'bills'), isTrue);
    st.payBill(b);
    expect(b.status, '支払済');
    expect(st.unpaidBill, isNull);
    // メッセージ：送信 → 病院が返信 → 未読
    expect(st.sendMsg('', photo: null), isNotNull);
    expect(st.sendMsg('右目が少し赤いです', photo: 'p-komugi'), isNull);
    st.evReply();
    expect(st.unreadMsgs, 1);
    expect(st.myMsgs.where((m) => m.from == 'owner').every((m) => m.answered), isTrue);
    st.readMsgs();
    expect(st.unreadMsgs, 0);
    // 文字の大きさは初期化しても残る
    st.setFontScale(1.3);
    st.reset('B');
    expect(st.s.fontScale, 1.3);
  });
}
