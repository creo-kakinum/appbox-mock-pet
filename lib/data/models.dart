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
    List<Membership>? members,
  }) : members = members ?? [];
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
  List<Membership> members;

  bool isMember(String c) => members.any((m) => m.clinic == c);

  Json toJson() => {
        'id': id, 'name': name, 'email': email, 'password': password, 'phone': phone, 'app': app,
        'consentVer': consentVer, 'notif': notif, 'deleteAt': deleteAt, 'deleted': deleted,
        'members': members.map((e) => e.toJson()).toList(),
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
        members: _list(j['members'], Membership.fromJson),
      );
}

class Pet {
  Pet({required this.id, required this.owner, required this.name, required this.sp, required this.breed, required this.birth});
  final String id;
  final String owner;
  final String name;
  final String sp;
  final String breed;
  final String birth;
  Json toJson() => {'id': id, 'owner': owner, 'name': name, 'sp': sp, 'breed': breed, 'birth': birth};
  factory Pet.fromJson(Json j) => Pet(
      id: j['id'] as String,
      owner: j['owner'] as String,
      name: j['name'] as String,
      sp: j['sp'] as String,
      breed: j['breed'] as String,
      birth: j['birth'] as String);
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
  });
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
  Json toJson() => {
        'id': id, 'owner': owner, 'pet': pet, 'date': date, 'time': time,
        'menu': menu, 'detail': detail, 'clinic': clinic, 'status': status, 'src': src,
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
  Note({required this.id, required this.owner, required this.date, required this.title, required this.body, required this.kind, this.read = false, this.link});
  final String id;
  final String owner;
  final String date;
  final String title;
  final String body;
  final String kind; // リマインド / お知らせ / 予約 / キャンセル待ち
  bool read;
  final ResLink? link;
  Json toJson() => {'id': id, 'owner': owner, 'date': date, 'title': title, 'body': body, 'kind': kind, 'read': read, 'link': link?.toJson()};
  factory Note.fromJson(Json j) => Note(
      id: j['id'] as String,
      owner: j['owner'] as String,
      date: j['date'] as String,
      title: j['title'] as String,
      body: j['body'] as String,
      kind: j['kind'] as String,
      read: (j['read'] as bool?) ?? false,
      link: j['link'] == null ? null : ResLink.fromJson(Map<String, dynamic>.from(j['link'] as Map)));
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
  });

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

  Json toJson() => {
        'v': 2,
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
      };

  factory AppState.fromJson(Json j) {
    if (((j['v'] as num?) ?? 0).toInt() != 2) throw const FormatException('old version');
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
