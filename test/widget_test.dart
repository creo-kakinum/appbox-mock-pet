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
}
