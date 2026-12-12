import '../core/dates.dart';
import 'models.dart';

/// 検証シナリオごとの初期データ（REQ-VET-026）。すべて架空の模擬データ。日付は今日を基準に作る。
///  A：初めてアプリを使う（会員登録・同意・通知許可・QR）
///  B：予防リマインドから予約
///  C：満枠とキャンセル待ち
AppState seed(String sc) {
  final t = realToday();
  final cyc = <String, Map<String, int>>{
    '犬': {'狂犬病ワクチン': 365, '混合ワクチン': 365, 'フィラリア予防': 30, 'ノミ・ダニ予防': 30, '健康診断': 365},
    '猫': {'3種混合ワクチン': 365, 'ノミ・ダニ予防': 30, '健康診断': 365},
  };
  Membership mem(String no, int daysAgo) => Membership(clinic: 'c1', no: no, at: addDays(t, -daysAgo));

  final owners = <String, Owner>{
    'o-demo': Owner(
      id: 'o-demo',
      name: '検証 太郎',
      email: 'demo@example.com',
      password: 'mock1234',
      phone: '090-0000-0001',
      app: true,
      stamps: sc == 'A' ? 0 : 3,
      consentVer: sc == 'A' ? 0 : 1,
      notif: sc == 'A' ? 'unset' : 'granted',
      members: sc == 'A' ? [] : [mem('0012-3456', 40)],
    ),
    'o-sakura': Owner(
        id: 'o-sakura', name: '仮名 さくら', email: 'sakura@example.com', password: 'mock1234', phone: '090-0000-0004',
        app: true, consentVer: 1, notif: 'granted', members: [mem('0024-4037', 200)]),
    'o-hanako': Owner(id: 'o-hanako', name: '模擬 花子', phone: '090-0000-0002', members: [mem('0025-4074', 300)]),
    'o-ichiro': Owner(id: 'o-ichiro', name: '見本 一郎', phone: '090-0000-0003', members: [mem('0026-4111', 250)]),
  };
  final pets = [
    Pet(id: 'p-komugi', owner: 'o-demo', name: 'こむぎ', sp: '犬', breed: 'トイ・プードル', birth: '2021-04-02', features: 'アプリコット色・赤い首輪・右耳に小さな白い毛', chip: '392000000123456', trimStyle: 'テディベアカット（顔まわり丸め）', trimNote: '足先は短め。耳の中は苦手なのでやさしく'),
    Pet(id: 'p-mike', owner: 'o-demo', name: 'ミケ', sp: '猫', breed: '雑種', birth: '2018-${addDays(t, 5).substring(5)}'),
    Pet(id: 'p-momo', owner: 'o-sakura', name: 'モモ', sp: '犬', breed: '柴', birth: '2020-06-10'),
    Pet(id: 'p-pochi', owner: 'o-hanako', name: 'ポチ', sp: '犬', breed: 'ミックス', birth: '2018-03-03'),
    Pet(id: 'p-leo', owner: 'o-ichiro', name: 'レオ', sp: '猫', breed: 'アメショー', birth: '2022-01-20'),
  ];
  var n = 0;
  Rec r(String pet, String type, int inDays) {
    final sp = pets.firstWhere((p) => p.id == pet).sp;
    final next = addDays(t, inDays);
    return Rec(id: 'r${n++}', pet: pet, type: type, date: addDays(next, -cyc[sp]![type]!), next: next, clinic: 'c1');
  }

  final s = AppState(
    scenario: sc,
    today: t,
    termsVer: 1,
    session: null,
    owners: owners,
    pets: pets,
    recs: [
      r('p-komugi', '混合ワクチン', 15),
      r('p-komugi', '狂犬病ワクチン', 130),
      r('p-komugi', 'フィラリア予防', 20),
      r('p-mike', '3種混合ワクチン', 40),
      r('p-mike', 'ノミ・ダニ予防', 9),
      r('p-momo', '混合ワクチン', 4),
      r('p-pochi', '混合ワクチン', 16),
      r('p-leo', '3種混合ワクチン', 25),
    ],
    cyc: cyc,
    notifyDays: [14, 3],
    caps: {
      'c1': {'診療': 2, '予防': 2, 'トリミング': 1},
      'c2': {'診療': 2, '予防': 2, 'トリミング': 1},
      'c3': {'診療': 2, '予防': 1, 'トリミング': 1},
    },
    closedWd: {'c1': [7], 'c2': [7, 3], 'c3': [7]},
    closed: {'c1': [addDays(t, 19)], 'c2': [], 'c3': []},
    res: [],
    wait: [],
    notes: [],
    sent: {},
    extlog: [],
    tpls: [
      Tpl(id: 't1', name: '予防リマインド（標準）', kind: 'リマインド', body: '{ペット名}ちゃんの{予防}の時期が近づいています（予定日 {予定日}）。アプリからご予約いただけます。', approved: true),
      Tpl(id: 't2', name: '年末年始の休診', kind: 'お知らせ', body: '年末年始は休診します。お薬のご用意はお早めにどうぞ。', approved: false),
    ],
    fb: [],
    checkins: [],
    weights: [],
    coupons: [],
    meds: [],
    diary: [],
    surveys: [],
  );
  var v = 0;
  void mk(String o, String pet, String date, String time, String menu, {String detail = '', String src = '電話'}) {
    s.res.add(Reservation(id: 'v${v++}', owner: o, pet: pet, date: date, time: time, menu: menu, detail: detail, clinic: 'c1', src: src));
  }

  mk('o-hanako', 'p-pochi', t, '09:30', '予防', detail: '混合ワクチン');
  mk('o-ichiro', 'p-leo', t, '10:00', '診療');
  mk('o-sakura', 'p-momo', t, '16:30', 'トリミング', src: 'アプリ');
  mk('o-hanako', 'p-pochi', addDays(t, 2), '10:00', '診療');

  if (sc != 'A') {
    mk('o-demo', 'p-mike', t, '17:00', '予防', detail: 'ノミ・ダニ予防', src: 'アプリ');
    s.notes.add(Note(id: 'n0', owner: 'o-demo', date: addDays(t, -40), title: clinics['c1']!, body: '会員登録ありがとうございます。予防の時期はアプリでお知らせします。', kind: 'お知らせ', read: true));
    s.session = 'o-demo';
    s.coupons.add(Coupon(id: 'cp0', owner: 'o-demo', title: '爪切り無料', desc: 'アプリ会員登録の特典です。受付でこの画面を見せてください。', until: addDays(t, 30)));
  }
  // おうちのお薬（毎月）
  if (sc != 'A') {
    s.meds.addAll([
      Med(id: 'md1', pet: 'p-komugi', name: 'フィラリア予防薬（チュアブル）', every: 30, last: addDays(t, -28), stock: 2),
      Med(id: 'md2', pet: 'p-mike', name: 'ノミ・ダニ予防薬（滴下）', every: 30, last: addDays(t, -12), stock: 5),
    ]);
    s.owners['o-demo']!.family.add(FamilyMember(name: '検証 花子（妻）', email: 'hanako.family@example.com', joined: true));
  }
  // 体調日記（直近10日）
  if (sc != 'A') {
    for (var i = 10; i >= 1; i--) {
      final bad = i == 3;
      s.diary.add(DiaryEntry(id: 'dy$i', pet: 'p-komugi', date: addDays(t, -i), appetite: bad ? 0 : 2, energy: bad ? 1 : 2, stool: i == 4 ? 1 : 2, note: bad ? '朝ごはんを半分残した' : ''));
    }
    // 前回のトリミング（来院済み）
    s.res.add(Reservation(id: 'v-trim', owner: 'o-demo', pet: 'p-komugi', date: addDays(t, -45), time: '10:00', menu: 'トリミング', detail: 'テディベアカット（顔まわり丸め）', clinic: 'c1', status: '来院'));
  }
  // 体重の記録（月1回）
  final wk = {'p-komugi': [3.6, 3.7, 3.7, 3.8, 3.9, 3.8], 'p-mike': [4.6, 4.5, 4.5, 4.4, 4.4, 4.3], 'p-momo': [9.2, 9.4, 9.3, 9.5, 9.6, 9.6]};
  var wn = 0;
  wk.forEach((pet, list) {
    for (var i = 0; i < list.length; i++) {
      s.weights.add(Weight(id: 'wt${wn++}', pet: pet, date: addDays(t, -30 * (list.length - i)), kg: list[i]));
    }
  });
  // 本日の受付（順番待ち）
  s.checkins.addAll([
    Checkin(id: 'ck1', owner: 'o-hanako', pet: 'p-pochi', clinic: 'c1', date: t, no: 1, menu: '予防', status: '診察中'),
    Checkin(id: 'ck2', owner: 'o-ichiro', pet: 'p-leo', clinic: 'c1', date: t, no: 2, menu: '診療'),
    Checkin(id: 'ck3', owner: 'o-sakura', pet: 'p-momo', clinic: 'c1', date: t, no: 3, menu: 'トリミング'),
  ]);
  if (sc == 'C') {
    final d = addDays(t, 3);
    for (final tm in ['10:00', '10:30']) {
      mk('o-hanako', 'p-pochi', d, tm, '予防', detail: '混合ワクチン');
      mk('o-ichiro', 'p-leo', d, tm, '予防', detail: '3種混合ワクチン');
    }
    s.wait.add(WaitEntry(id: 'w0', owner: 'o-sakura', clinic: 'c1', date: d, time: '10:00', menu: '予防', at: '${addDays(t, -1)} 18:02'));
  }
  s.extlog.add('$t 検証データ（シナリオ$sc）を準備しました');
  if (sc != 'A') {
    final bd = addDays(t, -21);
    s.bills.add(Bill(
        id: 'bl-old', owner: 'o-demo', pet: 'p-komugi', clinic: 'c1', date: bd, no: 'R-${bd.replaceAll('-', '')}-031',
        items: [('診察料（再診）', 1100), ('ノミ・ダニ予防', 1980)], status: '支払済', paidBy: 'アプリ', paidAt: '$bd 11:42'));
    s.msgs.addAll([
      Msg(id: 'm-1', owner: 'o-demo', clinic: 'c1', from: 'owner', text: '先日いただいたお薬、ごはんに混ぜて飲ませても大丈夫でしょうか？',
          at: '${addDays(t, -6)} 19:12', read: true, answered: true),
      Msg(id: 'm-2', owner: 'o-demo', clinic: 'c1', from: 'clinic', text: 'ごはんに混ぜていただいて大丈夫です。全部食べたかだけ確認してください。食べ残すようなら、お気軽にご相談ください。',
          at: '${addDays(t, -5)} 09:40', read: true, by: '受付 森'),
    ]);
  }
  return s;
}
