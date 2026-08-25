import 'package:flutter/material.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  int _visibleSteps = 1;
  int _cardIndex = 0;
  bool _flipped = false;

  void _nextStep() =>
      setState(() => _visibleSteps = (_visibleSteps + 1).clamp(1, MockData.steps.length));

  void _nextCard() => setState(() {
        _cardIndex = (_cardIndex + 1) % MockData.cards.length;
        _flipped = false;
      });

  @override
  Widget build(BuildContext context) {
    final steps = MockData.steps.take(_visibleSteps).toList();
    final done = _visibleSteps >= MockData.steps.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 110),
      children: [
        ScreenHeader(
          'Learn',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x1FA9690C),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: const Color(0x38A9690C)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.local_fire_department_outlined, size: 14, color: LI.amber),
                const SizedBox(width: 6),
                Text('12 days', style: LI.text(11.5, w: FontWeight.w700, c: LI.amber)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _DueCard(),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: LI.card(radius: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome, size: 16, color: LI.violet),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Locked In walkthrough',
                        style: LI.text(12.5, w: FontWeight.w700, c: LI.violet)),
                  ),
                  Text('Problem 5', style: LI.text(11.5, w: FontWeight.w600, c: LI.inkA(0.5))),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F1ED),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: LI.border),
                ),
                child: Text('2x² − 8x + 6 = 0',
                    textAlign: TextAlign.center, style: LI.display(20, w: FontWeight.w500)),
              ),
              const SizedBox(height: 14),
              for (final s in steps) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0x266A58E0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(s.n, style: LI.text(11, w: FontWeight.w700, c: LI.violet)),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.title, style: LI.text(13.5, w: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text(s.body, style: LI.text(12.5, c: LI.inkA(0.6), h: 1.45)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
              ],
              if (!done)
                GestureDetector(
                  onTap: _nextStep,
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0x1F6A58E0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0x476A58E0)),
                    ),
                    child: Text('Show next step',
                        style: LI.text(13.5, w: FontWeight.w700, c: LI.violet)),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: LI.inkA(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: LI.borderStrong),
                        ),
                        child: Text('Mark done', style: LI.text(13.5, w: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0x1F6A58E0),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0x476A58E0)),
                        ),
                        child: Text('Explain simpler',
                            style: LI.text(13.5, w: FontWeight.w700, c: LI.violet)),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SectionTitle(
          'Flashcards from your scans',
          trailing: Text('24 due', style: LI.text(11.5, w: FontWeight.w700, c: LI.inkA(0.5))),
        ),
        const SizedBox(height: 11),
        _FlipCard(
          card: MockData.cards[_cardIndex],
          counter: 'Card ${_cardIndex + 1} of ${MockData.cards.length}',
          flipped: _flipped,
          onTap: () => setState(() => _flipped = !_flipped),
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(child: _GradeButton('Again', onTap: _nextCard)),
            const SizedBox(width: 9),
            Expanded(child: _GradeButton('Hard', onTap: _nextCard)),
            const SizedBox(width: 9),
            Expanded(
              flex: 13,
              child: _GradeButton('Good', primary: true, onTap: _nextCard),
            ),
          ],
        ),
      ],
    );
  }
}

class _DueCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LI.accentSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LI.accentA(0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(color: LI.amber, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              Text('DUE TOMORROW',
                  style: LI.text(11, w: FontWeight.w700, c: LI.amber).copyWith(letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 12),
          Text('Worksheet 7 — Quadratics', style: LI.display(19)),
          const SizedBox(height: 4),
          Text('Algebra II · 6 problems · 2 left', style: LI.text(12.5, c: LI.inkA(0.56))),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: LI.accent,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text('Continue',
                      style: LI.text(14, w: FontWeight.w700, c: Colors.white)),
                ),
              ),
              const SizedBox(width: 9),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: LI.surface,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: LI.borderStrong),
                ),
                child: Icon(Icons.arrow_forward_rounded, size: 18, color: LI.inkA(0.6)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FlipCard extends StatelessWidget {
  const _FlipCard({
    required this.card,
    required this.counter,
    required this.flipped,
    required this.onTap,
  });

  final Flashcard card;
  final String counter;
  final bool flipped;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: flipped ? 1 : 0),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
        builder: (context, t, _) {
          final showBack = t > 0.5;
          final angle = t * 3.1415926;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(3.1415926),
                    child: _face(back: true),
                  )
                : _face(back: false),
          );
        },
      ),
    );
  }

  Widget _face({required bool back}) {
    return Container(
      height: 200,
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: back ? LI.accentSoft : LI.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: back ? LI.accentA(0.28) : LI.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            back ? 'ANSWER' : card.source.toUpperCase(),
            style: LI
                .text(11, w: FontWeight.w700, c: back ? LI.accent : LI.inkA(0.46))
                .copyWith(letterSpacing: 1),
          ),
          back
              ? Text(card.back, style: LI.text(16, w: FontWeight.w600, h: 1.45))
              : Text(card.front, style: LI.display(20, w: FontWeight.w500)),
          Text(back ? counter : 'Tap to flip',
              style: LI.text(11.5, w: FontWeight.w600, c: LI.inkA(0.5))),
        ],
      ),
    );
  }
}

class _GradeButton extends StatelessWidget {
  const _GradeButton(this.label, {this.primary = false, required this.onTap});
  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? LI.accent : LI.inkA(0.05),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: primary ? LI.accent : LI.borderStrong),
        ),
        child: Text(
          label,
          style: LI.text(13.5,
              w: FontWeight.w700, c: primary ? Colors.white : LI.inkA(0.7)),
        ),
      ),
    );
  }
}
