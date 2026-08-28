import 'package:flutter/material.dart';

import '../models.dart';
import '../services/ai_service.dart';
import '../services/scan_record_store.dart';
import '../services/storage_service.dart';
import '../theme.dart';

/// One subject's filed scans — everything Locked In has categorized into
/// this class, most recent first. Tap a scan to review the full solve.
class ClassDetailScreen extends StatefulWidget {
  const ClassDetailScreen({super.key, required this.schoolClass});

  final SchoolClass schoolClass;

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  List<ScanRecord> _records = [];
  bool _loading = true;

  SchoolClass get _class => widget.schoolClass;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final storage = await StorageService.instance();
    if (!mounted) return;
    setState(() {
      _records = ScanRecordStore.loadForClass(storage, _class.tag);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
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
            Expanded(
              child: _loading
                  ? Center(child: CircularProgressIndicator(color: _class.color))
                  : _records.isEmpty
                      ? _EmptyState(schoolClass: _class)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                          itemCount: _records.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final record = _records[i];
                            return _ScanRow(
                              record: record,
                              color: _class.color,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => _ScanRecordDetailScreen(
                                    record: record,
                                    color: _class.color,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.schoolClass});
  final SchoolClass schoolClass;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration:
                  BoxDecoration(color: schoolClass.color.withAlpha(33), shape: BoxShape.circle),
              child: Icon(schoolClass.icon, size: 26, color: schoolClass.color),
            ),
            const SizedBox(height: 14),
            Text('Nothing scanned into ${schoolClass.name} yet',
                textAlign: TextAlign.center, style: LI.display(16)),
            const SizedBox(height: 6),
            Text(
              'Scan a ${schoolClass.name.toLowerCase()} problem and it lands here automatically.',
              textAlign: TextAlign.center,
              style: LI.text(12.5, c: LI.inkA(0.55), h: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanRow extends StatelessWidget {
  const _ScanRow({required this.record, required this.color, required this.onTap});
  final ScanRecord record;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final result = record.result;
    final count = result.problems.length;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: LI.card(),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color.withAlpha(33), borderRadius: BorderRadius.circular(11)),
              child: Icon(Icons.auto_awesome, size: 17, color: color),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(result.title,
                      overflow: TextOverflow.ellipsis, style: LI.text(13.5, w: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text('$count ${count == 1 ? 'problem' : 'problems'} · ${_when(record.timestamp)}',
                      style: LI.text(11.5, c: LI.inkA(0.54))),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: LI.inkA(0.4)),
          ],
        ),
      ),
    );
  }

  String _when(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.month}/${date.day}';
  }
}

/// Read-only review of one solved scan: every problem, its steps and
/// answer, plus the flashcards Gemini generated for it.
class _ScanRecordDetailScreen extends StatelessWidget {
  const _ScanRecordDetailScreen({required this.record, required this.color});
  final ScanRecord record;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final result = record.result;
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(result.title, style: LI.text(15, w: FontWeight.w700)),
                        Text(result.subject, style: LI.text(12, c: LI.inkA(0.5))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                children: [
                  for (var i = 0; i < result.problems.length; i++) ...[
                    _ProblemCard(problem: result.problems[i], index: i + 1, color: color),
                    const SizedBox(height: 12),
                  ],
                  if (result.flashcards.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Flashcards', style: LI.text(13, w: FontWeight.w700)),
                    const SizedBox(height: 10),
                    for (final card in result.flashcards) ...[
                      _FlashcardTile(card: card, color: color),
                      const SizedBox(height: 8),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProblemCard extends StatelessWidget {
  const _ProblemCard({required this.problem, required this.index, required this.color});
  final ScanProblem problem;
  final int index;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: LI.card(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Problem $index', style: LI.text(11.5, w: FontWeight.w700, c: color)),
          const SizedBox(height: 6),
          Text(problem.problem, style: LI.text(14, w: FontWeight.w600, h: 1.4)),
          const SizedBox(height: 12),
          for (final step in problem.steps) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.chevron_right_rounded, size: 16, color: LI.inkA(0.4)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(step.title, style: LI.text(12.5, w: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(step.body, style: LI.text(12, c: LI.inkA(0.6), h: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: LI.green.withAlpha(28), borderRadius: BorderRadius.circular(10)),
            child: Text('Answer: ${problem.answer}',
                style: LI.text(12.5, w: FontWeight.w700, c: LI.green)),
          ),
        ],
      ),
    );
  }
}

class _FlashcardTile extends StatefulWidget {
  const _FlashcardTile({required this.card, required this.color});
  final ScanFlashcard card;
  final Color color;

  @override
  State<_FlashcardTile> createState() => _FlashcardTileState();
}

class _FlashcardTileState extends State<_FlashcardTile> {
  bool _flipped = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _flipped = !_flipped),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: _flipped ? widget.color.withAlpha(24) : LI.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _flipped ? widget.color.withAlpha(70) : LI.border),
        ),
        child: Text(
          _flipped ? widget.card.back : widget.card.front,
          style: LI.text(13, w: FontWeight.w600, h: 1.4),
        ),
      ),
    );
  }
}
