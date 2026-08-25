import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});

  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> with SingleTickerProviderStateMixin {
  bool _listening = false;
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeader(
            'Voice',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: LI.surface,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: LI.borderStrong),
              ),
              child: Text('Chemistry', style: LI.text(11.5, w: FontWeight.w700, c: LI.inkA(0.7))),
            ),
          ),
          const SizedBox(height: 16),
          const _Bubble('Ready when you are. Want me to quiz you on cell respiration?'),
          const SizedBox(height: 10),
          const _Bubble('Yeah, but keep it simple.', mine: true),
          const SizedBox(height: 10),
          const _Bubble('Easy. Where in the cell does glycolysis happen?'),
          const Spacer(),
          Center(
            child: GestureDetector(
              onTap: () => setState(() => _listening = !_listening),
              child: SizedBox(
                width: 110,
                height: 110,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_listening)
                      AnimatedBuilder(
                        animation: _pulse,
                        builder: (_, __) => Container(
                          width: 76 + _pulse.value * 34,
                          height: 76 + _pulse.value * 34,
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
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _listening ? LI.accent : LI.surface,
                        border: Border.all(color: _listening ? LI.accent : LI.borderStrong),
                        boxShadow: _listening
                            ? [BoxShadow(color: LI.accentA(0.35), blurRadius: 30, offset: const Offset(0, 10))]
                            : null,
                      ),
                      child: Icon(Icons.mic_none_rounded,
                          size: 30, color: _listening ? Colors.white : LI.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              _listening ? 'Listening…' : 'Tap to talk',
              style: LI.text(13,
                  w: FontWeight.w700, c: _listening ? LI.accent : LI.inkA(0.5)),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: const [
                Pill('Quiz me'),
                SizedBox(width: 8),
                Pill('Explain simpler'),
                SizedBox(width: 8),
                Pill('Read my notes'),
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
