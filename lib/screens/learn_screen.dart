import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'class_detail_screen.dart';

/// A second way into the same per-subject scan lists Classes shows —
/// kept simple now that there's no separate AI-tutor system to justify a
/// distinct Learn experience.
class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 110),
      children: [
        const ScreenHeader('Learn', subtitle: 'Review what you\'ve scanned, by subject'),
        const SizedBox(height: 18),
        for (final c in MockData.classes) ...[
          _LearnClassCard(c),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _LearnClassCard extends StatelessWidget {
  const _LearnClassCard(this.data);
  final SchoolClass data;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ClassDetailScreen(schoolClass: data)),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: LI.card(radius: 18),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: data.color.withAlpha(33),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(data.icon, size: 22, color: data.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data.name, style: LI.text(15, w: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(data.course, style: LI.text(11.5, c: LI.inkA(0.54))),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: LI.inkA(0.4)),
          ],
        ),
      ),
    );
  }
}
