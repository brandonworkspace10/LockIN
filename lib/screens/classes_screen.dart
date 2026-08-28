import 'package:flutter/material.dart';
import '../models.dart';
import '../services/scan_record_store.dart';
import '../services/storage_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'class_detail_screen.dart';

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  Map<String, int> _counts = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final storage = await StorageService.instance();
    if (!mounted) return;
    final all = ScanRecordStore.loadAll(storage);
    final counts = <String, int>{};
    for (final record in all) {
      counts[record.classTag] = (counts[record.classTag] ?? 0) + 1;
    }
    setState(() => _counts = counts);
  }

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
          _ClassCard(
            data: c,
            scanCount: _counts[c.tag] ?? 0,
            onReturn: _loadCounts,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.data, required this.scanCount, required this.onReturn});
  final SchoolClass data;
  final int scanCount;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => ClassDetailScreen(schoolClass: data)))
          .then((_) => onReturn()),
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
                  Text(data.name, style: LI.text(14, w: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(data.course, style: LI.text(11.5, c: LI.inkA(0.54))),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: data.color.withAlpha(28),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                scanCount == 0 ? 'Empty' : '$scanCount ${scanCount == 1 ? 'scan' : 'scans'}',
                style: LI.text(11.5, w: FontWeight.w700, c: data.color),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 20, color: LI.inkA(0.4)),
          ],
        ),
      ),
    );
  }
}
