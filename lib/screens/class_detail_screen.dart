import 'package:flutter/material.dart';

import '../models.dart';
import '../services/ai_service.dart';
import '../theme.dart';

/// A class's overview: pick a topic, then chat with a mini AI teacher about it.
class ClassDetailScreen extends StatefulWidget {
  const ClassDetailScreen({super.key, required this.schoolClass});

  final SchoolClass schoolClass;

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  final _ai = AiService();
  late String _topic = widget.schoolClass.topics.first;
  final Map<String, List<ChatTurn>> _historyByTopic = {};
  final _questionController = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;

  SchoolClass get _class => widget.schoolClass;
  List<ChatTurn> get _turns => _historyByTopic.putIfAbsent(_topic, () => []);

  @override
  void dispose() {
    _questionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _selectTopic(String topic) {
    if (topic == _topic) return;
    setState(() => _topic = topic);
  }

  Future<void> _ask() async {
    final question = _questionController.text.trim();
    if (question.isEmpty || _sending) return;
    setState(() {
      _turns.add(ChatTurn(fromUser: true, text: question));
      _sending = true;
    });
    _questionController.clear();
    _scrollToEnd();
    try {
      final answer = await _ai.chatAboutTopic(
        subject: _class.name,
        topic: _topic,
        history: _turns,
      );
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
    final turns = _turns;
    return Scaffold(
      backgroundColor: LI.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 18, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                    color: LI.ink,
                  ),
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _class.color.withAlpha(33),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_class.icon, size: 20, color: _class.color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_class.name, style: LI.display(19)),
                        Text(_class.course, style: LI.text(12, c: LI.inkA(0.5))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, size: 14, color: _class.color),
                  const SizedBox(width: 6),
                  Text('Mini AI teacher', style: LI.text(12.5, w: FontWeight.w700, c: _class.color)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 36,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                scrollDirection: Axis.horizontal,
                itemCount: _class.topics.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final t = _class.topics[i];
                  final selected = t == _topic;
                  return GestureDetector(
                    onTap: () => _selectTopic(t),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? _class.color : LI.surface,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: selected ? _class.color : LI.border),
                      ),
                      child: Text(t,
                          style: LI.text(12.5,
                              w: FontWeight.w700, c: selected ? Colors.white : LI.inkA(0.66))),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: turns.isEmpty
                  ? _EmptyTopicState(topic: _topic, color: _class.color)
                  : ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      itemCount: turns.length + (_sending ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        if (i >= turns.length) {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.2, color: _class.color),
                            ),
                          );
                        }
                        final t = turns[i];
                        return _ChatBubble(text: t.text, mine: t.fromUser, color: _class.color);
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Container(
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
                        controller: _questionController,
                        style: LI.text(13.5),
                        decoration: InputDecoration.collapsed(
                          hintText: 'Ask about $_topic…',
                          hintStyle: LI.text(13.5, c: LI.inkA(0.4)),
                        ),
                        onSubmitted: (_) => _ask(),
                      ),
                    ),
                    GestureDetector(
                      onTap: _sending ? null : _ask,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(color: _class.color, shape: BoxShape.circle),
                        child: const Icon(Icons.arrow_upward_rounded, size: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTopicState extends StatelessWidget {
  const _EmptyTopicState({required this.topic, required this.color});
  final String topic;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color.withAlpha(33), shape: BoxShape.circle),
              child: Icon(Icons.chat_bubble_outline_rounded, size: 24, color: color),
            ),
            const SizedBox(height: 14),
            Text('Ask anything about $topic',
                textAlign: TextAlign.center, style: LI.display(16)),
            const SizedBox(height: 6),
            Text('Your teacher will explain concepts, walk through problems, and answer questions.',
                textAlign: TextAlign.center, style: LI.text(12.5, c: LI.inkA(0.55), h: 1.4)),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.text, required this.mine, required this.color});
  final String text;
  final bool mine;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: mine ? color.withAlpha(38) : LI.surface,
            border: Border.all(color: mine ? color.withAlpha(77) : LI.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(mine ? 16 : 5),
              bottomRight: Radius.circular(mine ? 5 : 16),
            ),
          ),
          child: Text(text, style: LI.text(13.5, w: mine ? FontWeight.w600 : FontWeight.w500, h: 1.4)),
        ),
      ),
    );
  }
}
