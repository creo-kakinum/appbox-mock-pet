import 'dart:typed_data';

/// 主なデータ（要件 6.1）。項目の詳細は基本設計で確定する。すべてモック用の模擬データ。
const Map<String, String> clinics = {
  'c1': 'さくら動物病院 本院',
  'c2': 'さくら動物病院 駅前院',
  'c3': 'さくら動物病院 みなと院',
};
const Map<String, String> clinicCodes = {'c1': 'SKR-1001', 'c2': 'SKR-1002', 'c3': 'SKR-1003'};
const Map<String, String> clinicTels = {'c1': '03-0000-0001', 'c2': '03-0000-0002', 'c3': '03-0000-0003'};
const List<String> kTimes = [
  '09:00', '09:30', '10:00', '10:30', '11:00', '11:30',
  '16:00', '16:30', '17:00', '17:30', '18:00', '18:30',
];
const List<String> kMenus = ['診療', '予防', 'トリミング'];
const String kHours = '9:00〜12:00／16:00〜19:00';
const Map<String, String> clinicAddr = {
  'c1': '東京都さくら区さくら1-2-3（模擬）',
  'c2': '東京都さくら区駅前4-5-6（模擬）',
  'c3': '東京都さくら区みなと7-8-9（模擬）',
};
const int kStampGoal = 5;

String shortClinic(String id) => (clinics[id] ?? id).replaceFirst('さくら動物病院 ', '');

typedef Json = Map<String, dynamic>;

List<T> _list<T>(dynamic j, T Function(Json) f) =>
    (j as List? ?? const []).map((e) => f(Map<String, dynamic>.from(e as Map))).toList();

Map<String, Map<String, int>> _mmi(dynamic j) => (j as Map).map((k, v) => MapEntry(
    k as String, (v as Map).map((k2, v2) => MapEntry(k2 as String, (v2 as num).toInt()))));

class Membership {
  Membership({required this.clinic, required this.no, required this.at});
  final String clinic;
  final String no;
  final String at;
  Json toJson() => {'clinic': clinic, 'no': no, 'at': at};
  factory Membership.fromJson(Json j) =>
      Membership(clinic: j['clinic'] as String, no: j['no'] as String, at: j['at'] as String);
}

/// 体調日記（0=悪い 1=ふつう 2=よい）
class DiaryEntry {
  DiaryEntry({required this.id, required this.pet, required this.date, required this.appetite, required this.energy, required this.stool, this.note = ''});
  final String id;
  final String pet;
  final String date;
  final int appetite;
  final int energy;
  final int stool;
  final String note;
  bool get concern => appetite == 0 || energy == 0 || stool == 0;
  Json toJson() => {'id': id, 'pet': pet, 'date': date, 'appetite': appetite, 'energy': energy, 'stool': stool, 'note': note};
  factory DiaryEntry.fromJson(Json j) => DiaryEntry(
      id: j['id'] as String,
      pet: j['pet'] as String,
      date: j['date'] as String,
      appetite: (j['appetite'] as num).toInt(),
      energy: (j['energy'] as num).toInt(),
      stool: (j['stool'] as num).toInt(),
      note: (j['note'] as String?) ?? '');
}

/// 来院後アンケート（NPS：0〜10）
class Survey {
  Survey({required this.id, required this.owner, required this.res, required this.clinic, required this.date, this.score, this.tags = '', this.comment = ''});
  final String id;
  final String owner;
  final String res;
  final String clinic;
  final String date;
  int? score;
  String tags;
  String comment;
  bool get answered => score != null;
  Json toJson() => {'id': id, 'owner': owner, 'res': res, 'clinic': clinic, 'date': date, 'score': score, 'tags': tags, 'comment': comment};
  factory Survey.fromJson(Json j) => Survey(
      id: j['id'] as String,
      owner: j['owner'] as String,
      res: j['res'] as String,
      clinic: j['clinic'] as String,
      date: j['date'] as String,
      score: (j['score'] as num?)?.toInt(),
      tags: (j['tags'] as String?) ?? '',
      comment: (j['comment'] as String?) ?? '');
}

/// 料金の目安（モックの金額・税込）。利用者の声「料金が分かりにくい」への対応
const kPrice = <String, int>{
  '診察料（再診）': 1100,
  '初診料': 1650,
  '狂犬病ワクチン': 3300,
  '混合ワクチン': 7700,
  '3種混合ワクチン': 5500,
  'フィラリア予防': 1650,
  'ノミ・ダニ予防': 1980,
  '健康診断': 11000,
  'トリミング': 6600,
};
const kPriceNote = <String, String>{
  'フィラリア予防': '1か月分・体重で変わります',
  'ノミ・ダニ予防': '1か月分・体重で変わります',
  '健康診断': '血液検査・尿検査を含む基本コース',
  'トリミング': '小型犬シャンプー＆カット・犬種で変わります',
  '狂犬病ワクチン': '別途 注射済票 ¥550',
  '診察料（再診）': '検査・お薬は別途',
};
int priceOf(String menu, String? detail) =>
    menu == '予防' ? (kPrice[detail] ?? 0) : menu == 'トリミング' ? kPrice['トリミング']! : kPrice['診察料（再診）']!;
String yen(int n) {
  final s = n.toString();
  final b = StringBuffer('¥');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

const kPlaces = ['待合室', '車・院外', '猫用の静かなエリア'];

/// お会計（来院後に病院から届く明細。アプリで支払うと会計待ちなし）
class Bill {
  Bill({required this.id, required this.owner, required this.pet, required this.clinic, required this.date, required this.items, required this.no,
      this.status = '未払い', this.paidBy = '', this.paidAt = ''});
  final String id;
  final String owner;
  final String pet;
  final String clinic;
  final String date;
  final List<(String, int)> items;
  final String no;
  String status; // 未払い / 支払済 / 窓口
  String paidBy;
  String paidAt;
  int get total => items.fold(0, (a, x) => a + x.$2);
  Json toJson() => {
        'id': id, 'owner': owner, 'pet': pet, 'clinic': clinic, 'date': date, 'no': no, 'status': status, 'paidBy': paidBy, 'paidAt': paidAt,
        'items': [for (final x in items) [x.$1, x.$2]],
      };
  factory Bill.fromJson(Json j) => Bill(
      id: j['id'] as String,
      owner: j['owner'] as String,
      pet: j['pet'] as String,
      clinic: j['clinic'] as String,
      date: j['date'] as String,
      no: j['no'] as String,
      status: j['status'] as String,
      paidBy: (j['paidBy'] as String?) ?? '',
      paidAt: (j['paidAt'] as String?) ?? '',
      items: [for (final x in j['items'] as List) ((x as List)[0] as String, (x[1] as num).toInt())]);
}

/// 病院とのメッセージ
class Msg {
  Msg({required this.id, required this.owner, required this.clinic, required this.from, required this.text, required this.at,
      this.photo, this.read = false, this.answered = false, this.by = ''});
  final String id;
  final String owner;
  final String clinic;
  final String from; // owner / clinic
  final String text;
  final String at; // yyyy-mm-dd hh:mm
  final String? photo; // 写真（模擬）に写っているペットのID
  bool read;
  bool answered;
  final String by;
  Json toJson() => {'id': id, 'owner': owner, 'clinic': clinic, 'from': from, 'text': text, 'at': at, 'photo': photo, 'read': read, 'answered': answered, 'by': by};
  factory Msg.fromJson(Json j) => Msg(
      id: j['id'] as String,
      owner: j['owner'] as String,
      clinic: j['clinic'] as String,
      from: j['from'] as String,
      text: j['text'] as String,
      at: j['at'] as String,
      photo: j['photo'] as String?,
      read: (j['read'] as bool?) ?? false,
      answered: (j['answered'] as bool?) ?? false,
      by: (j['by'] as String?) ?? '');
}

/// 家族共有のメンバー
class FamilyMember {
  FamilyMember({required this.name, required this.email, this.notify = true, this.joined = false});
  final String name;
  final String email;
  bool notify;
  bool joined;
  Json toJson() => {'name': name, 'email': email, 'notify': notify, 'joined': joined};
  factory FamilyMember.fromJson(Json j) =>
      FamilyMember(name: j['name'] as String, email: j['email'] as String, notify: (j['notify'] as bool?) ?? true, joined: (j['joined'] as bool?) ?? false);
}

/// おうちで飲ませるお薬（病院が処方したものを登録）
class Med {
  Med({required this.id, required this.pet, required this.name, required this.every, required this.last, required this.stock});
  final String id;
  final String pet;
  final String name;
  final int every; // 何日ごと
  String last; // 最後に飲ませた日
  int stock; // 残り回数
  Json toJson() => {'id': id, 'pet': pet, 'name': name, 'every': every, 'last': last, 'stock': stock};
  factory Med.fromJson(Json j) => Med(
      id: j['id'] as String,
      pet: j['pet'] as String,
      name: j['name'] as String,
      every: (j['every'] as num).toInt(),
      last: j['last'] as String,
      stock: (j['stock'] as num).toInt());
}

/// 飼い主（アプリ会員とアプリ未登録の両方）
class Owner {
  Owner({
    required this.id,
    required this.name,
    this.email = '',
    this.password = '',
    this.phone = '',
    this.app = false,
    this.consentVer = 0,
    this.notif = 'unset',
    this.deleteAt,
    this.deleted = false,
    this.stamps = 0,
    List<Membership>? members,
    List<FamilyMember>? family,
  })  : members = members ?? [],
        family = family ?? [];
  final String id;
  String name;
  String email;
  String password; // モックのため平文（本番は認証基盤で管理）
  String phone;
  bool app;
  int consentVer;
  String notif; // unset / granted / denied
  String? deleteAt;
  bool deleted;
  int stamps;
  List<Membership> members;

  /// 家族共有（招待した家族）
  List<FamilyMember> family;

  bool isMember(String c) => members.any((m) => m.clinic == c);

  Json toJson() => {
        'id': id, 'name': name, 'email': email, 'password': password, 'phone': phone, 'app': app,
        'consentVer': consentVer, 'notif': notif, 'deleteAt': deleteAt, 'deleted': deleted, 'stamps': stamps,
        'members': members.map((e) => e.toJson()).toList(),
        'family': family.map((e) => e.toJson()).toList(),
      };
  factory Owner.fromJson(Json j) => Owner(
        id: j['id'] as String,
        name: j['name'] as String,
        email: (j['email'] as String?) ?? '',
        password: (j['password'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        app: (j['app'] as bool?) ?? false,
        consentVer: ((j['consentVer'] as num?) ?? 0).toInt(),
        notif: (j['notif'] as String?) ?? 'unset',
        deleteAt: j['deleteAt'] as String?,
        deleted: (j['deleted'] as bool?) ?? false,
        stamps: ((j['stamps'] as num?) ?? 0).toInt(),
        members: _list(j['members'], Membership.fromJson),
        family: _list(j['family'], FamilyMember.fromJson),
      );
}

class Pet {
  Pet({required this.id, required this.owner, required this.name, required this.sp, required this.breed, required this.birth, this.features = '', this.chip = '', this.trimStyle = '', this.trimNote = ''});
  final String id;
  final String owner;
  final String name;
  final String sp;
  final String breed;
  final String birth;

  /// 迷子・災害カード用（毛色・特徴、マイクロチップ番号）
  String features;
  String chip;

  /// トリミングカルテ（スタイル・好み）
  String trimStyle;
  String trimNote;
  Json toJson() => {'id': id, 'owner': owner, 'name': name, 'sp': sp, 'breed': breed, 'birth': birth, 'features': features, 'chip': chip, 'trimStyle': trimStyle, 'trimNote': trimNote};
  factory Pet.fromJson(Json j) => Pet(
      id: j['id'] as String,
      owner: j['owner'] as String,
      name: j['name'] as String,
      sp: j['sp'] as String,
      breed: j['breed'] as String,
      birth: j['birth'] as String,
      features: (j['features'] as String?) ?? '',
      chip: (j['chip'] as String?) ?? '',
      trimStyle: (j['trimStyle'] as String?) ?? '',
      trimNote: (j['trimNote'] as String?) ?? '');
}

/// 予防記録
class Rec {
  Rec({required this.id, required this.pet, required this.type, required this.date, required this.next, required this.clinic});
  final String id;
  final String pet;
  final String type;
  String date;
  String next;
  String clinic;
  Json toJson() => {'id': id, 'pet': pet, 'type': type, 'date': date, 'next': next, 'clinic': clinic};
  factory Rec.fromJson(Json j) => Rec(
      id: j['id'] as String,
      pet: j['pet'] as String,
      type: j['type'] as String,
      date: j['date'] as String,
      next: j['next'] as String,
      clinic: j['clinic'] as String);
}

class Reservation {
  Reservation({
    required this.id,
    required this.owner,
    this.pet,
    required this.date,
    required this.time,
    required this.menu,
    this.detail = '',
    required this.clinic,
    this.status = '予約',
    this.src = 'アプリ',
    Map<String, String>? q,
  }) : q = q ?? {};
  final String id;
  final String owner;
  String? pet;
  String date;
  String time;
  String menu;
  String detail;
  String clinic;
  String status; // 予約 / 来院 / 未来院 / 取消
  String src; // アプリ / 通知から / AI相談から / 予約サービス / 電話

  /// Web問診票（来院前に飼い主が入力）
  Map<String, String> q;
  Json toJson() => {
        'id': id, 'owner': owner, 'pet': pet, 'date': date, 'time': time,
        'menu': menu, 'detail': detail, 'clinic': clinic, 'status': status, 'src': src, 'q': q,
      };
  factory Reservation.fromJson(Json j) => Reservation(
        id: j['id'] as String,
        owner: j['owner'] as String,
        pet: j['pet'] as String?,
        date: j['date'] as String,
        time: j['time'] as String,
        menu: j['menu'] as String,
        detail: (j['detail'] as String?) ?? '',
        clinic: j['clinic'] as String,
        status: j['status'] as String,
        src: j['src'] as String,
        q: j['q'] == null ? null : Map<String, String>.from(j['q'] as Map),
      );
}

class WaitEntry {
  WaitEntry({required this.id, required this.owner, required this.clinic, required this.date, required this.time, required this.menu, required this.at});
  final String id;
  final String owner;
  final String clinic;
  final String date;
  final String time;
  final String menu;
  final String at;
  Json toJson() => {'id': id, 'owner': owner, 'clinic': clinic, 'date': date, 'time': time, 'menu': menu, 'at': at};
  factory WaitEntry.fromJson(Json j) => WaitEntry(
      id: j['id'] as String,
      owner: j['owner'] as String,
      clinic: j['clinic'] as String,
      date: j['date'] as String,
      time: j['time'] as String,
      menu: j['menu'] as String,
      at: j['at'] as String);
}

/// 通知から予約画面へ渡す内容（REQ-VET-007-AC02）
class ResLink {
  ResLink({required this.clinic, required this.menu, this.pet, this.detail, this.date, this.time});
  final String clinic;
  final String menu;
  final String? pet;
  final String? detail;
  final String? date;
  final String? time;
  Json toJson() => {'clinic': clinic, 'menu': menu, 'pet': pet, 'detail': detail, 'date': date, 'time': time};
  factory ResLink.fromJson(Json j) => ResLink(
      clinic: j['clinic'] as String,
      menu: j['menu'] as String,
      pet: j['pet'] as String?,
      detail: j['detail'] as String?,
      date: j['date'] as String?,
      time: j['time'] as String?);
}

class Note {
  Note({required this.id, required this.owner, required this.date, required this.title, required this.body, required this.kind, this.read = false, this.link, this.go});
  final String id;
  final String owner;
  final String date;
  final String title;
  final String body;
  final String kind; // リマインド / お知らせ / 予約 / キャンセル待ち
  bool read;
  final ResLink? link;

  /// 開く画面（checkin / bills / msg）。予約画面以外へ案内する通知で使う
  final String? go;
  Json toJson() => {'id': id, 'owner': owner, 'date': date, 'title': title, 'body': body, 'kind': kind, 'read': read, 'link': link?.toJson(), 'go': go};
  factory Note.fromJson(Json j) => Note(
      id: j['id'] as String,
      owner: j['owner'] as String,
      date: j['date'] as String,
      title: j['title'] as String,
      body: j['body'] as String,
      kind: j['kind'] as String,
      read: (j['read'] as bool?) ?? false,
      link: j['link'] == null ? null : ResLink.fromJson(Map<String, dynamic>.from(j['link'] as Map)),
      go: j['go'] as String?);
}

/// 通知テンプレート（REQ-VET-017：獣医師が承認したものだけを配信に使う）
class Tpl {
  Tpl({required this.id, required this.name, required this.kind, required this.body, this.approved = false});
  final String id;
  final String name;
  final String kind; // リマインド / お知らせ
  final String body;
  bool approved;
  Json toJson() => {'id': id, 'name': name, 'kind': kind, 'body': body, 'approved': approved};
  factory Tpl.fromJson(Json j) => Tpl(
      id: j['id'] as String,
      name: j['name'] as String,
      kind: j['kind'] as String,
      body: j['body'] as String,
      approved: (j['approved'] as bool?) ?? false);
}

/// フィードバック（REQ-VET-025）。スクリーンショットは端末メモリ内のみに保持する。
class FeedbackItem {
  FeedbackItem({required this.screen, required this.device, required this.at, required this.kind, required this.text, this.shot, this.hasShot = false});
  final String screen;
  final String device;
  final String at;
  final String kind;
  final String text;
  final Uint8List? shot;
  final bool hasShot;
  Json toJson() => {'screen': screen, 'device': device, 'at': at, 'kind': kind, 'text': text, 'hasShot': hasShot || shot != null};
  factory FeedbackItem.fromJson(Json j) => FeedbackItem(
      screen: j['screen'] as String,
      device: j['device'] as String,
      at: j['at'] as String,
      kind: j['kind'] as String,
      text: j['text'] as String,
      hasShot: (j['hasShot'] as bool?) ?? false);
}

/// 来院の受付（順番待ち）
class Checkin {
  Checkin({required this.id, required this.owner, required this.pet, required this.clinic, required this.date, required this.no, required this.menu, this.status = '待ち', this.place = '待合室'});
  final String id;
  final String owner;
  final String? pet;
  final String clinic;
  final String date;
  final int no;
  final String menu;
  String status; // 待ち / 診察中 / 完了

  /// 待つ場所（待合室 / 車・院外 / 猫用の静かなエリア）
  final String place;
  Json toJson() => {'id': id, 'owner': owner, 'pet': pet, 'clinic': clinic, 'date': date, 'no': no, 'menu': menu, 'status': status, 'place': place};
  factory Checkin.fromJson(Json j) => Checkin(
      id: j['id'] as String,
      owner: j['owner'] as String,
      pet: j['pet'] as String?,
      clinic: j['clinic'] as String,
      date: j['date'] as String,
      no: (j['no'] as num).toInt(),
      menu: j['menu'] as String,
      status: j['status'] as String,
      place: (j['place'] as String?) ?? '待合室');
}

/// 体重の記録
class Weight {
  Weight({required this.id, required this.pet, required this.date, required this.kg});
  final String id;
  final String pet;
  final String date;
  final double kg;
  Json toJson() => {'id': id, 'pet': pet, 'date': date, 'kg': kg};
  factory Weight.fromJson(Json j) =>
      Weight(id: j['id'] as String, pet: j['pet'] as String, date: j['date'] as String, kg: (j['kg'] as num).toDouble());
}

/// クーポン（APPBOX標準のクーポン機能を想定）
class Coupon {
  Coupon({required this.id, required this.owner, required this.title, required this.desc, required this.until, this.used = false, this.from = '病院'});
  final String id;
  final String owner;
  final String title;
  final String desc;
  final String until;
  final String from; // 病院 / スタンプ
  bool used;
  Json toJson() => {'id': id, 'owner': owner, 'title': title, 'desc': desc, 'until': until, 'used': used, 'from': from};
  factory Coupon.fromJson(Json j) => Coupon(
      id: j['id'] as String,
      owner: j['owner'] as String,
      title: j['title'] as String,
      desc: j['desc'] as String,
      until: j['until'] as String,
      used: (j['used'] as bool?) ?? false,
      from: (j['from'] as String?) ?? '病院');
}

/// アプリ全体の状態。モックではこの JSON を端末内に保存する。
class AppState {
  AppState({
    required this.scenario,
    required this.today,
    required this.termsVer,
    required this.session,
    required this.owners,
    required this.pets,
    required this.recs,
    required this.cyc,
    required this.notifyDays,
    required this.caps,
    required this.closedWd,
    required this.closed,
    required this.res,
    required this.wait,
    required this.notes,
    required this.sent,
    required this.extlog,
    required this.tpls,
    required this.fb,
    required this.checkins,
    required this.weights,
    required this.coupons,
    required this.meds,
    required this.diary,
    required this.surveys,
    Map<String, int>? delay,
    List<Bill>? bills,
    List<Msg>? msgs,
    this.fontScale = 1.0,
  })  : delay = delay ?? {'c1': 0, 'c2': 0, 'c3': 0},
        bills = bills ?? [],
        msgs = msgs ?? [];

  String scenario;
  String today;
  int termsVer;

  /// この端末でログインしている飼い主のID（未ログインは null）
  String? session;
  Map<String, Owner> owners;
  List<Pet> pets;
  List<Rec> recs;
  Map<String, Map<String, int>> cyc;
  List<int> notifyDays;
  Map<String, Map<String, int>> caps;

  /// 定休の曜日（DateTime.weekday：1=月 … 7=日）
  Map<String, List<int>> closedWd;
  Map<String, List<String>> closed;
  List<Reservation> res;
  List<WaitEntry> wait;
  List<Note> notes;
  Map<String, bool> sent;
  List<String> extlog;
  List<Tpl> tpls;
  List<FeedbackItem> fb;
  List<Checkin> checkins;
  List<Weight> weights;
  List<Coupon> coupons;
  List<Med> meds;
  List<DiaryEntry> diary;
  List<Survey> surveys;

  /// 病院ごとの本日の診察の遅れ（分）
  Map<String, int> delay;
  List<Bill> bills;
  List<Msg> msgs;

  /// 文字の大きさ（この端末の表示だけ）
  double fontScale;

  Json toJson() => {
        'v': 6,
        'scenario': scenario,
        'today': today,
        'termsVer': termsVer,
        'session': session,
        'owners': owners.map((k, v) => MapEntry(k, v.toJson())),
        'pets': pets.map((e) => e.toJson()).toList(),
        'recs': recs.map((e) => e.toJson()).toList(),
        'cyc': cyc,
        'notifyDays': notifyDays,
        'caps': caps,
        'closedWd': closedWd,
        'closed': closed,
        'res': res.map((e) => e.toJson()).toList(),
        'wait': wait.map((e) => e.toJson()).toList(),
        'notes': notes.map((e) => e.toJson()).toList(),
        'sent': sent,
        'extlog': extlog,
        'tpls': tpls.map((e) => e.toJson()).toList(),
        'fb': fb.map((e) => e.toJson()).toList(),
        'checkins': checkins.map((e) => e.toJson()).toList(),
        'weights': weights.map((e) => e.toJson()).toList(),
        'coupons': coupons.map((e) => e.toJson()).toList(),
        'meds': meds.map((e) => e.toJson()).toList(),
        'diary': diary.map((e) => e.toJson()).toList(),
        'surveys': surveys.map((e) => e.toJson()).toList(),
        'delay': delay,
        'bills': bills.map((e) => e.toJson()).toList(),
        'msgs': msgs.map((e) => e.toJson()).toList(),
        'fontScale': fontScale,
      };

  factory AppState.fromJson(Json j) {
    if (((j['v'] as num?) ?? 0).toInt() != 6) throw const FormatException('old version');
    return AppState(
      scenario: j['scenario'] as String,
      today: j['today'] as String,
      termsVer: (j['termsVer'] as num).toInt(),
      session: j['session'] as String?,
      owners: (j['owners'] as Map).map((k, v) => MapEntry(k as String, Owner.fromJson(Map<String, dynamic>.from(v as Map)))),
      pets: _list(j['pets'], Pet.fromJson),
      recs: _list(j['recs'], Rec.fromJson),
      cyc: _mmi(j['cyc']),
      notifyDays: (j['notifyDays'] as List).map((e) => (e as num).toInt()).toList(),
      caps: _mmi(j['caps']),
      closedWd: (j['closedWd'] as Map).map((k, v) => MapEntry(k as String, (v as List).map((e) => (e as num).toInt()).toList())),
      closed: (j['closed'] as Map).map((k, v) => MapEntry(k as String, (v as List).map((e) => e as String).toList())),
      res: _list(j['res'], Reservation.fromJson),
      wait: _list(j['wait'], WaitEntry.fromJson),
      notes: _list(j['notes'], Note.fromJson),
      sent: (j['sent'] as Map).map((k, v) => MapEntry(k as String, v as bool)),
      extlog: (j['extlog'] as List).map((e) => e as String).toList(),
      tpls: _list(j['tpls'], Tpl.fromJson),
      fb: _list(j['fb'], FeedbackItem.fromJson),
      checkins: _list(j['checkins'], Checkin.fromJson),
      weights: _list(j['weights'], Weight.fromJson),
      coupons: _list(j['coupons'], Coupon.fromJson),
      meds: _list(j['meds'], Med.fromJson),
      diary: _list(j['diary'], DiaryEntry.fromJson),
      surveys: _list(j['surveys'], Survey.fromJson),
      delay: (j['delay'] as Map).map((k, v) => MapEntry(k as String, (v as num).toInt())),
      bills: _list(j['bills'], Bill.fromJson),
      msgs: _list(j['msgs'], Msg.fromJson),
      fontScale: ((j['fontScale'] as num?) ?? 1).toDouble(),
    );
  }
}

/// 予約画面の入力中の内容
class ResDraft {
  String? clinic;
  String menu = '予防';
  String? pet;
  String? detail;
  String? date;
  String? time;
  String? editId;
  bool fromNotice = false;

  /// 多頭まとめ予約：一緒に予約する子
  Set<String> extraPets = {};
}

/// AI相談の確認カード（予約の提案）
class Proposal {
  Proposal({required this.id, required this.clinic, required this.menu, required this.pet, required this.detail, required this.date, required this.time});
  final String id;
  final String clinic;
  final String menu;
  final String pet;
  final String detail;
  final String date;
  final String time;
  String? done;
}

/// AI相談の1メッセージ（端末メモリ内のみ）
class ChatMsg {
  ChatMsg.user(this.text)
      : isUser = true,
        prop = null;
  ChatMsg.ai(this.text, {this.prop}) : isUser = false;
  final bool isUser;
  String text;
  bool thinking = false;
  final Proposal? prop;
}
