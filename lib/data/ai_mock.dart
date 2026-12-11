import '../core/dates.dart';
import 'models.dart';
import 'store.dart';

/// AI相談の模擬応答（モック：本物のAIは呼び出さない）。
/// 本番では生成AIの呼び出しに差し替える（個人を特定できる情報は送らない：NFR-VET-24）。
class AiReply {
  AiReply(this.text, [this.prop]);
  final String text;
  final Proposal? prop;
}

class MockAi {
  MockAi(this.st);
  final AppStore st;

  static bool _has(String t, String pattern) => RegExp(pattern).hasMatch(t);

  /// 「来週の土曜」「12/24」「明日」などから日付を読む
  String? parseWhen(String t) {
    final today = st.today;
    String? d;
    if (_has(t, '明後日|あさって')) {
      d = addDays(today, 2);
    } else if (_has(t, '明日|あした|今日|きょう')) {
      d = addDays(today, 1);
    }
    final md = RegExp(r'(\d{1,2})\s*[月/]\s*(\d{1,2})').firstMatch(t);
    final dOnly = RegExp(r'(\d{1,2})日').firstMatch(t);
    final base = parseDay(today);
    if (md != null) {
      var x = fmtDay(DateTime(base.year, int.parse(md.group(1)!), int.parse(md.group(2)!)));
      if (x.compareTo(today) <= 0) x = fmtDay(DateTime(base.year + 1, int.parse(md.group(1)!), int.parse(md.group(2)!)));
      d = x;
    } else if (dOnly != null) {
      var x = fmtDay(DateTime(base.year, base.month, int.parse(dOnly.group(1)!)));
      if (x.compareTo(today) <= 0) x = fmtDay(DateTime(base.year, base.month + 1, int.parse(dOnly.group(1)!)));
      d = x;
    }
    final wm = RegExp('([月火水木金土日])曜').firstMatch(t);
    if (wm != null) {
      final wd = weekdayJa.indexOf(wm.group(1)!) + 1;
      var x = addDays(today, 1);
      if (_has(t, '来週')) x = addDays(today, 8 - base.weekday);
      while (weekdayOf(x) != wd) {
        x = addDays(x, 1);
      }
      d = x;
    } else if (d == null && _has(t, '来週')) {
      d = addDays(today, 8 - base.weekday);
    } else if (d == null && _has(t, '週末')) {
      var x = addDays(today, 1);
      while (weekdayOf(x) != 6) {
        x = addDays(x, 1);
      }
      d = x;
    }
    return d;
  }

  String? parseTime(String t) {
    final m = RegExp(r'(\d{1,2})\s*[:時]\s*(\d{2}|半)?').firstMatch(t);
    if (m == null) return null;
    var h = int.parse(m.group(1)!);
    if (_has(t, '午後|夕方') && h < 12) h += 12;
    if (h < 9 && !_has(t, '午前')) h += 12;
    final g2 = m.group(2);
    final mm = g2 == '半' ? '30' : (g2 ?? '00');
    return '${h.toString().padLeft(2, '0')}:$mm';
  }

  AiReply reply(String raw) {
    final o = st.me!;
    final t = raw.replaceAll(RegExp(r'\s+'), '');
    final s = st.s;
    final ps = st.petsOf(o.id);
    final cs = o.members.map((m) => m.clinic).toList();
    Pet? pet;
    for (final p in ps) {
      if (t.contains(p.name)) pet = p;
    }
    pet ??= ps.isEmpty ? null : ps.first;

    // 症状・薬の相談：医療的な判断はしない（要件 4.2、第4回ヒアリング）
    if (_has(t, '吐|嘔吐|下痢|咳|せき|元気がない|元気ない|食べない|食欲|血|痛|けいれん|痙攣|震え|ぐったり|かゆ|痒|熱|誤飲|食べてしまった|飲み込|病気|薬|量') && !_has(t, '予約')) {
      final tel = cs.isEmpty ? 'かかりつけの病院' : '${clinics[cs.first]}（${clinicTels[cs.first]}）';
      return AiReply('ご心配ですね。申し訳ありませんが、症状の判断やお薬についてのご案内は、AIではできません（医療的な判断になるため）。\n\n'
          '・気になる症状がある場合は、$telへお電話ください。\n'
          '・ぐったりしている、呼吸が苦しそう、けいれんしている、異物を飲み込んだ、などの場合は、すぐに夜間救急へご連絡ください。\n\n'
          '受診のご予約をご希望でしたら、「明日の診療の予約を取りたい」のようにお伝えいただければ空きをお調べします。');
    }
    if (cs.isEmpty) {
      return AiReply('まだ病院の会員登録がお済みでないようです。受付で見せてもらうQRコードを「ホーム」から読み取ると、予約や予防のお知らせが使えるようになります。');
    }
    if (_has(t, 'キャンセル|取り消|取消|変更')) {
      final rs = st.myUpcomingRes();
      if (rs.isEmpty) return AiReply('現在、これからのご予約はありません。新しくご予約される場合は、ご希望の日にちやメニューをお知らせください。');
      final lines = rs.map((r) => '・${jd(r.date)} ${r.time} ${r.menu}${r.detail.isEmpty ? '' : '（${r.detail}）'}／${st.petOf(r.pet)?.name ?? ''}').join('\n');
      return AiReply('現在のご予約はこちらです。\n$lines\n\n変更・取り消しは「予約」→「自分の予約一覧」から、各予約の「変更」「取り消す」ボタンでできます。取り消した枠は、キャンセル待ちの方へ順番にご案内されます。');
    }
    if (_has(t, '休診|休み|定休|営業|診療時間|何時から|何時まで|開いて') && !_has(t, '予約')) {
      final txt = cs.map((c) {
        final wd = (s.closedWd[c] ?? const <int>[]).map((i) => weekdayJa[i - 1]).join('・');
        final cl = (s.closed[c] ?? const <String>[]).where((d) => d.compareTo(st.today) >= 0).map(jd).join('、');
        return '${clinics[c]}\n・診療時間：$kHours\n・定休日：$wd曜日\n・臨時休診：${cl.isEmpty ? '予定なし' : cl}';
      }).join('\n\n');
      return AiReply('$txt\n\n休診日は予約画面の日付にも「休診」と表示されます。');
    }
    if (_has(t, '持ち物|持って|もってい')) {
      return AiReply('ご来院の際は、次のものをお持ちください。\n・アプリの診察券（受付で画面を見せてください）\n・ワクチンや予防薬の証明書があればお持ちください（アプリの健康手帳でも確認できます）\n・犬の場合はリードやキャリーバッグ、猫の場合はキャリーケース\n\n初めての病院では、これまでの予防の記録があるとスムーズです。');
    }
    if (_has(t, '予約|空き|空いて|取りたい|取れ|行きたい|受けたい|うけたい')) {
      return _booking(t, pet, cs.first);
    }
    if (_has(t, 'いつ|次|予定|時期|期限|まだ') && _has(t, 'ワクチン|予防|フィラリア|ノミ|ダニ|狂犬病|注射')) {
      final named = ps.any((p) => t.contains(p.name));
      final rs = s.recs.where((r) => ps.any((p) => p.id == r.pet) && (!named || r.pet == pet?.id)).toList()
        ..sort((a, b) => a.next.compareTo(b.next));
      if (rs.isEmpty) return AiReply('まだ予防の記録がありません。病院で予防を受けると、次回の予定日が自動で健康手帳に入ります。');
      final lines = rs.map((r) {
        final dd = diffDays(st.today, r.next);
        return '・${st.petOf(r.pet)?.name}：${r.type} ${jd(r.next)}（${dd < 0 ? '予定日を過ぎています' : 'あと$dd日'}）';
      }).join('\n');
      return AiReply('次の予防の予定です。\n$lines\n\n予定日の${s.notifyDays.join('日前と')}日前にお知らせします。ご予約もこちらで承れます。');
    }
    if (_has(t, 'フィラリア')) {
      return AiReply('フィラリア予防は、一般的には蚊が出始めてから1か月後ごろに始め、蚊がいなくなってから1か月後ごろまで、毎月続けるのが目安とされています。始める前に血液検査をすることもあります。\n\nお住まいの地域やペットの状態で時期が変わるため、具体的な開始日やお薬は獣医師にご相談ください。');
    }
    if (_has(t, 'ノミ|ダニ')) {
      return AiReply('ノミ・ダニ予防は、毎月1回のお薬で続けるのが一般的な目安です。暖かい時期だけでなく、通年で続けることがすすめられる場合もあります。\n\nお薬の種類や量はペットの体重や体調で変わるため、獣医師にご相談ください。');
    }
    if (_has(t, 'ありがとう')) return AiReply('どういたしまして。ほかにもご予約や予防のことでお困りのことがあれば、いつでもお声がけください。');
    if (_has(t, 'こんにちは|こんばんは|おはよう|はじめまして')) {
      return AiReply('こんにちは。ご予約の空き確認や予約の手続き、予防の時期、休診日などをご案内します。どうぞお気軽にお聞きください。');
    }
    return AiReply('お問い合わせありがとうございます。申し訳ありませんが、この内容はAIではお答えできませんでした。\n\n'
        'AIでご案内できるのは、予約の空き確認と予約、予防の時期、休診日・診療時間、アプリの使い方です。それ以外のご相談は${clinics[cs.first]}（${clinicTels[cs.first]}）へお電話ください。');
  }

  AiReply _booking(String t, Pet? pet, String c) {
    final s = st.s;
    if (pet == null) return AiReply('ご予約の前に、ペットの登録をお願いします。「健康手帳」の「＋ ペットを追加」から登録できます。');
    final menu = _has(t, 'トリミング|カット|シャンプー')
        ? 'トリミング'
        : _has(t, '診療|診察|みてほしい|診て')
            ? '診療'
            : '予防';
    var detail = '';
    if (menu == '予防') {
      final types = (s.cyc[pet.sp] ?? const <String, int>{}).keys.toList();
      String? pick(String key) {
        for (final x in types) {
          if (x.contains(key)) return x;
        }
        return null;
      }

      String? found;
      for (final x in types) {
        if (t.contains(x.replaceAll('ワクチン', ''))) found = x;
      }
      found ??= _has(t, 'フィラリア')
          ? pick('フィラリア')
          : _has(t, 'ノミ|ダニ')
              ? pick('ノミ')
              : _has(t, '狂犬病')
                  ? pick('狂犬病')
                  : _has(t, 'ワクチン')
                      ? pick('混合')
                      : null;
      if (found == null) {
        final rs = s.recs.where((r) => r.pet == pet.id).toList()..sort((a, b) => a.next.compareTo(b.next));
        found = rs.isEmpty ? (types.isEmpty ? '' : types.first) : rs.first.type;
      }
      detail = found ?? '';
    }
    final want = parseWhen(t);
    final tm = parseTime(t);
    final am = _has(t, '午前|朝');
    final pm = _has(t, '午後|夕方|夜');
    bool okT(String x) => (!am || x.compareTo('12:00') < 0) && (!pm || x.compareTo('12:00') >= 0);
    if (want != null && st.isClosed(c, want)) {
      return AiReply('${jd(want)}は${clinics[c]}の休診日です。前後の日でお調べしましょうか？「${jd(addDays(want, 1))}はどう？」のようにお知らせください。');
    }
    final start = want ?? addDays(st.today, 1);
    final days = <({String d, List<String> open})>[];
    for (var k = 0; k < (want != null ? 1 : 7) && days.length < 3; k++) {
      final x = addDays(start, k);
      if (st.isClosed(c, x)) continue;
      final open = kTimes.where((x2) => !st.isFull(c, x, x2, menu) && okT(x2)).toList();
      if (open.isNotEmpty) days.add((d: x, open: open));
    }
    if (days.isEmpty) {
      final alt = <String>[];
      for (var k = 1; k <= 10 && alt.length < 2; k++) {
        final x = addDays(start, k);
        if (st.isClosed(c, x)) continue;
        final open = kTimes.where((x2) => !st.isFull(c, x, x2, menu)).toList();
        if (open.isNotEmpty) alt.add('・${jd(x)} ${open.take(4).join('、')}');
      }
      return AiReply('${want != null ? '${jd(want)}の' : ''}$menuの枠は埋まっています。キャンセル待ちに登録すると、空きが出たときにお知らせします（予約画面で満枠の時間を選ぶと登録できます）。'
          '${alt.isEmpty ? '' : '\n\n近い日の空き：\n${alt.join('\n')}'}');
    }
    var pickDay = days.first;
    var time = pickDay.open.first;
    if (tm != null) {
      for (final dd in days) {
        if (dd.open.contains(tm)) {
          pickDay = dd;
          time = tm;
          break;
        }
      }
    }
    final prop = Proposal(id: 'pp${DateTime.now().microsecondsSinceEpoch}', clinic: c, menu: menu, pet: pet.id, detail: menu == '予防' ? detail : '', date: pickDay.d, time: time);
    final lines = days.map((dd) => '・${jd(dd.d)}：${dd.open.take(5).join('、')}${dd.open.length > 5 ? ' ほか' : ''}').join('\n');
    final miss = tm != null && time != tm ? 'ご希望の$tmは埋まっているため、' : '';
    return AiReply('${clinics[c]}の$menu${menu == '予防' ? '（$detail）' : ''}の空きをお調べしました。\n$lines\n\n'
        '$miss${pet.name}ちゃんで ${jd(pickDay.d)} $time の内容を下に表示しました。よろしければ「この内容で予約する」を押してください。別の時間がよければお知らせください。', prop);
  }
}
