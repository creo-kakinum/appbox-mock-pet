import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import 'common.dart';

const _terms = '本アプリは、さくら動物病院（以下「当院」）が提供する会員アプリです。診察券の表示、ペットの予防記録の確認、予約、お知らせの受信、AIによる案内に利用できます。AIによる案内は一般的な情報であり、診断や治療の判断ではありません。';
const _privacy = '当院は、飼い主様の氏名・連絡先・ペットの情報・予約と予防の記録を、予防の案内と予約の受付のために利用します。他の病院から閲覧されることはありません。AIには氏名・連絡先など個人を特定できる情報を送りません。削除の申請から30日以内に削除します。';

Widget _termsBox(int ver) => Container(
      height: 190,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFD6E1E3))),
      child: SingleChildScrollView(
        child: Text('利用規約（第$ver版）\n$_terms\n\nプライバシーポリシー\n$_privacy', style: const TextStyle(fontSize: 13)),
      ),
    );

Widget _errors(List<String> er) => er.isEmpty
    ? const SizedBox.shrink()
    : Padding(padding: const EdgeInsets.only(top: 10), child: Notice(Text(er.join('\n')), color: const Color(0xFFFDE5E1)));

/// APP-00 はじめに
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-00 はじめに';
    final st = StoreScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const SizedBox(height: 36),
          Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            PetAvatar(Pet(id: 'w-dog', owner: '', name: '犬', sp: '犬', breed: '', birth: ''), size: 96),
            Transform.translate(
                offset: const Offset(-12, 0),
                child: PetAvatar(Pet(id: 'w-cat5', owner: '', name: '猫', sp: '猫', breed: '', birth: ''), size: 78)),
          ]),
          const SizedBox(height: 16),
          const Center(child: Text('さくら動物病院', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kInk))),
          const SizedBox(height: 6),
          const Center(
              child: Text('予防の時期のお知らせ・予約・診察券を、\nひとつのアプリで', textAlign: TextAlign.center, style: TextStyle(color: kMute, height: 1.5))),
          const SizedBox(height: 28),
          if (st.pendingJoin != null)
            Notice(Text('受付のQRを読み取りました：${clinics[st.pendingJoin]}。会員登録またはログインすると、この病院の診察券が入ります。')),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)), onPressed: () => st.setAuthView('signup'), child: const Text('はじめての方（会員登録）')),
          const SizedBox(height: 10),
          OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)), onPressed: () => st.setAuthView('login'), child: const Text('ログイン')),
          const SizedBox(height: 18),
          Section(children: [
            const Text('テスト用アカウント（ワンタップでログイン）', style: TextStyle(color: kMute, fontSize: 12)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kAcc, minimumSize: const Size.fromHeight(46)),
                  onPressed: () => st.login('demo@example.com', 'mock1234'),
                  child: const Text('検証 太郎'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                  onPressed: () => st.login('sakura@example.com', 'mock1234'),
                  child: const Text('仮名 さくら'),
                ),
              ),
            ]),
          ]),
        ]),
      ),
    );
  }
}

/// APP-01 会員登録・規約同意（REQ-VET-001）
class SignupPage extends StatefulWidget {
  const SignupPage({super.key});
  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  // モック：テスト用の値を入れておき、「登録する」を押すだけで進めるようにする
  final name = TextEditingController(text: '模擬 一子');
  final email = TextEditingController(text: 'tester${DateTime.now().millisecondsSinceEpoch % 100000}@example.com');
  final pass = TextEditingController(text: 'mock1234');
  final pass2 = TextEditingController(text: 'mock1234');
  bool agree = true;
  List<String> er = [];
  @override
  void dispose() {
    for (final c in [name, email, pass, pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-01 会員登録・規約同意';
    final st = StoreScope.of(context);
    InputDecoration deco(String l, [String? h]) => InputDecoration(labelText: l, hintText: h, border: const OutlineInputBorder());
    return Scaffold(
      appBar: AppBar(title: const Text('会員登録'), leading: BackButton(onPressed: () => st.setAuthView('welcome'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: name, decoration: deco('お名前 *', '例：模擬 一子')),
        const SizedBox(height: 10),
        TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: deco('メールアドレス *', '例：tester1@example.com')),
        const SizedBox(height: 10),
        TextField(controller: pass, obscureText: true, decoration: deco('パスワード *（8文字以上）')),
        const SizedBox(height: 10),
        TextField(controller: pass2, obscureText: true, decoration: deco('パスワード（確認） *')),
        const SizedBox(height: 12),
        _termsBox(st.s.termsVer),
        CheckboxListTile(
          value: agree,
          onChanged: (v) => setState(() => agree = v ?? false),
          title: const Text('利用規約とプライバシーポリシーに同意します'),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        _errors(er),
        const SizedBox(height: 8),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => setState(() => er = st.signup(name: name.text, email: email.text, pass: pass.text, pass2: pass2.text, agree: agree)),
          child: const Text('登録する'),
        ),
        const SizedBox(height: 6),
        const Text('テスト用の値を入力済みです。そのまま「登録する」を押せます。普段お使いのパスワードは使わないでください。', style: TextStyle(color: Colors.black54, fontSize: 13)),
      ]),
    );
  }
}

/// APP-03 ログイン（REQ-VET-003）。テスト用アカウントの値を入力済み。
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController(text: 'demo@example.com');
  final pass = TextEditingController(text: 'mock1234');
  String? err;
  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-03 ログイン';
    final st = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('ログイン'), leading: BackButton(onPressed: () => st.setAuthView('welcome'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'メールアドレス', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'パスワード', border: OutlineInputBorder())),
        if (err != null) _errors([err!]),
        const SizedBox(height: 14),
        FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => setState(() => err = st.login(email.text, pass.text)),
            child: const Text('ログイン')),
        const SizedBox(height: 8),
        const Text('テスト用アカウントの値を入力済みです（もう1人：sakura@example.com／mock1234）。', style: TextStyle(color: Colors.black54, fontSize: 13)),
      ]),
    );
  }
}

/// APP-01 規約の再同意（REQ-VET-001-AC02）
class ConsentPage extends StatefulWidget {
  const ConsentPage({super.key});
  @override
  State<ConsentPage> createState() => _ConsentPageState();
}

class _ConsentPageState extends State<ConsentPage> {
  bool agree = false;
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-01 規約の再同意';
    final st = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('利用規約が改訂されました'), automaticallyImplyLeading: false),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Notice(Text('改訂内容（第${st.s.termsVer}版）\n・お知らせの配信目的に「キャンペーンの案内」を追加しました\n・データの保存期間を明記しました')),
        _termsBox(st.s.termsVer),
        CheckboxListTile(
          value: agree,
          onChanged: (v) => setState(() => agree = v ?? false),
          title: const Text('改訂後の内容に同意します'),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        FilledButton(onPressed: agree ? st.reconsent : null, child: const Text('同意して進む')),
      ]),
    );
  }
}

/// APP-02 通知の許可（REQ-VET-002）：用途を説明してから OS の許可を求める（モック：OSの確認に似せた表示）
class NotifPage extends StatelessWidget {
  const NotifPage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-02 通知の許可';
    final st = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('通知について'), automaticallyImplyLeading: false),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('予防の時期を、お知らせします', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('ワクチン・予防薬の予定日の${st.s.notifyDays.join('日前と')}日前、予約の前日にお知らせします。通知からそのまま予約できます。病院からの休診のお知らせも届きます。'),
          ]),
        ),
        const SizedBox(height: 12),
        const Text('このあとスマホの確認画面が出ます。許可しなくても、アプリ内の「お知らせ」で同じ内容を確認できます。', style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 16),
        FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => _ask(context, st), child: const Text('次へ')),
      ]),
    );
  }

  Future<void> _ask(BuildContext context, AppStore st) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: const Text('“さくら動物病院”は通知を送信します。よろしいですか？', style: TextStyle(fontSize: 16)),
        content: const Text('通知方法は、テキスト、サウンド、アイコンバッジが利用できる可能性があります。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('許可しない')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('許可')),
        ],
      ),
    );
    st.answerNotif(ok == true);
  }
}

/// APP-14 削除完了（REQ-VET-004）
class DeletedPage extends StatelessWidget {
  const DeletedPage({super.key});
  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-14 削除完了';
    final st = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('アカウント削除'), automaticallyImplyLeading: false),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('削除が完了しました', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('個人データを削除し、登録メール宛に完了通知を送りました。', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: st.afterDeleted, child: const Text('最初の画面へ')),
          ]),
        ),
      ),
    );
  }
}
