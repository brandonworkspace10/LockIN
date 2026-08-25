import 'package:flutter/material.dart';

import '../services/ai_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});

  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> with SingleTickerProviderStateMixin {
  final _ai = AiService();
  final _turns = <ChatTurn>[
    const ChatTurn(
      fromUser: false,
      text: "Hey! Ask me anything, or tap a suggestion below to get started.",
    ),
  ];
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;

  bool _listening = false;
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _sending) return;
    setState(() {
      _turns.add(ChatTurn(fromUser: true, text: trimmed));
      _sending = true;
    });
    _inputController.clear();
    _scrollToEnd();
    try {
      final answer = await _ai.generalChat(history: _turns);
      if (!mounted) return;
      setState(() {
        _turns.add(ChatTurn(fromUser: false, text: answer));
        _sending = false;
      });
      _scrollToEnd();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      final message = e is AiServiceException ? e.message : "Couldn't get an answer.";
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ScreenHeader('Voice'),
          const SizedBox(height: 14),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              itemCount: _turns.length + (_sending ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                if (i >= _turns.length) {
                  return const Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: LI.accent),
                    ),
                  );
                }
                final t = _turns[i];
                return _Bubble(t.text, mine: t.fromUser);
              },
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: GestureDetector(
              onTap: () => setState(() => _listening = !_listening),
              child: SizedBox(
                width: 92,
                height: 92,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_listening)
                      AnimatedBuilder(
                        animation: _pulse,
                        builder: (_, __) => Container(
                          width: 64 + _pulse.value * 28,
                          height: 64 + _pulse.value * 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: LI.accentA((1 - _pulse.value) * 0.6),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _listening ? LI.accent : LI.surface,
                        border: Border.all(color: _listening ? LI.accent : LI.borderStrong),
                        boxShadow: _listening
                            ? [BoxShadow(color: LI.accentA(0.35), blurRadius: 26, offset: const Offset(0, 8))]
                            : null,
                      ),
                      child: Icon(Icons.mic_none_rounded,
                          size: 26, color: _listening ? Colors.white : LI.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              _listening ? 'Voice input coming soon — type for now' : 'Type below, or tap to talk (soon)',
              style: LI.text(11.5, w: FontWeight.w600, c: LI.inkA(0.45)),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Pill('Quiz me', onTap: () => _send('Quiz me on what we\'ve been talking about.')),
                const SizedBox(width: 8),
                Pill('Explain simpler', onTap: () => _send('Can you explain that more simply?')),
                const SizedBox(width: 8),
                Pill('Read my notes', onTap: () => _send('Help me study — where should I start?')),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: LI.surface,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: LI.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    style: LI.text(13.5),
                    decoration: InputDecoration.collapsed(
                      hintText: 'Ask anything…',
                      hintStyle: LI.text(13.5, c: LI.inkA(0.4)),
                    ),
                    onSubmitted: _send,
                  ),
                ),
                GestureDetector(
                  onTap: _sending ? null : () => _send(_inputController.text),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(color: LI.accent, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_upward_rounded, size: 18, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.text, {this.mine = false});
  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: mine ? LI.accentA(0.14) : LI.surface,
            border: Border.all(color: mine ? LI.accentA(0.28) : LI.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(mine ? 16 : 5),
              bottomRight: Radius.circular(mine ? 5 : 16),
            ),
          ),
          child: Text(text,
              style: LI.text(13.5, w: mine ? FontWeight.w600 : FontWeight.w500, h: 1.45)),
        ),
      ),
    );
  }
}
