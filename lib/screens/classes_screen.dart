import 'package:flutter/material.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'class_detail_screen.dart';

class ClassesScreen extends StatelessWidget {
  const ClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 110),
      children: [
        ScreenHeader(
          'Classes',
          subtitle: 'Fall semester · ${MockData.classes.length} classes',
          trailing: Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LI.surfaceAlt,
              shape: BoxShape.circle,
              border: Border.all(color: LI.borderStrong),
            ),
            child: Text('AK', style: LI.text(12.5, w: FontWeight.w700, c: LI.accent)),
          ),
        ),
        const SizedBox(height: 18),
        const SearchBarStub('Search your material'),
        const SizedBox(height: 18),
        for (final c in MockData.classes) ...[
          _ClassCard(c),
          const SizedBox(height: 10),
        ],
        const DashedAction(label: 'Add a class', icon: Icons.add_rounded),
      ],
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard(this.data);
  final SchoolClass data;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ClassDetailScreen(schoolClass: data)),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: LI.card(),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: data.color.withAlpha(33),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(data.icon, size: 22, color: data.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          data.name,
                          overflow: TextOverflow.ellipsis,
                          style: LI.text(14, w: FontWeight.w700),
                        ),
                      ),
                      Text('${(data.progress * 100).round()}%',
                          style: LI.text(11.5, w: FontWeight.w700, c: LI.inkA(0.5))),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(data.meta, style: LI.text(11.5, c: LI.inkA(0.54))),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: LinearProgressIndicator(
                      value: data.progress,
                      minHeight: 4,
                      backgroundColor: LI.inkA(0.08),
                      valueColor: AlwaysStoppedAnimation(data.color),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, size: 20, color: LI.inkA(0.4)),
          ],
        ),
      ),
    );
  }
}
