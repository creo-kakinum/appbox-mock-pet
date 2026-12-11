import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'common.dart';

/// APP-15 AI相談（モック：本物のAIは呼び出さず、本物らしく応答する）
class AiTab extends StatefulWidget {
  const AiTab({super.key});
  @override
  State<AiTab> createState() => _AiTabState();
}

class _AiTabState extends State<AiTab> {
  final input = TextEditingController();
  final scroll = ScrollController();
  static const suggests = ['来週の土曜日に予防の予約を取りたい', '次のワクチンはいつ？', 'フィラリア予防はいつまで続けるの？', '休診日を教えて', '予約をキャンセルしたい'];

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _send(AppStore st, String text) {
    if (text.trim().isEmpty || st.chatBusy) return;
    input.clear();
    st.sendChat(text);
  }

  @override
  Widget build(BuildContext context) {
    currentScreen = 'APP-15 AI相談';
    final st = StoreScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
    });
    final tel = st.me!.members.isEmpty ? '' : '（${shortClinic(st.me!.members.first.clinic)} ${clinicTels[st.me!.members.first.clinic]}）';
    return Column(children: [
      Expanded(
        child: ListView(controller: scroll, padding: const EdgeInsets.all(14), children: [
          _bubble(false, 'こんにちは。さくら動物病院のAIアシスタントです。予約の空き確認や予約の手続き、予防の時期、休診日などをご案内します。\n\n病気の診断・お薬の判断はできません。気になる症状があるときは病院へお電話ください$tel。'),
          if (st.chat.isEmpty)
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final s in suggests) ActionChip(label: Text(s, style: const TextStyle(fontSize: 13)), onPressed: () => _send(st, s)),
            ]),
          for (final m in st.chat)
            if (m.prop != null) _propCard(st, m.prop!) else _bubble(m.isUser, m.text, thinking: m.thinking),
        ]),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFD6E1E3)))),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: input,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (v) => _send(st, v),
              decoration: InputDecoration(
                hintText: 'メッセージを入力',
                isDense: true,
                filled: true,
                fillColor: const Color(0xFFEEF3F4),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(width: 6),
          st.chatBusy
              ? OutlinedButton(onPressed: st.stopChat, child: const Text('停止'))
              : FilledButton(onPressed: () => _send(st, input.text), child: const Text('送信')),
        ]),
      ),
    ]);
  }

  Widget _bubble(bool user, String text, {bool thinking = false}) => Align(
        alignment: user ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          constraints: const BoxConstraints(maxWidth: 320),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: user ? kPri : Colors.white,
            border: user ? null : Border.all(color: const Color(0xFFD6E1E3)),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(user ? 16 : 4),
              bottomRight: Radius.circular(user ? 4 : 16),
            ),
          ),
          child: Text(text, style: TextStyle(color: user ? Colors.white : (thinking ? Colors.black45 : Colors.black87), fontSize: 14)),
        ),
      );

  Widget _propCard(AppStore st, Proposal p) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kAcc, width: 2)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Pill('予約の内容（確認）', bg: kAcc, fg: Colors.white),
          const SizedBox(height: 6),
          Text('${jd(p.date)} ${p.time}　${p.menu}${p.detail.isEmpty ? '' : '（${p.detail}）'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          Text('${clinics[p.clinic]}・${st.petOf(p.pet)?.name ?? ''}', style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 8),
          if (p.done != null)
            Notice(Text(p.done!), color: const Color(0xFFE2F5EA))
          else
            Wrap(spacing: 8, children: [
              FilledButton(style: FilledButton.styleFrom(backgroundColor: kAcc), onPressed: () => st.confirmProposal(p), child: const Text('この内容で予約する')),
              OutlinedButton(onPressed: () => st.rejectProposal(p), child: const Text('やめる')),
            ]),
        ]),
      );
}
