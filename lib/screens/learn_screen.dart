import 'package:flutter/material.dart';

import '../models.dart';
import '../services/storage_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'class_detail_screen.dart';

/// The Learn tab: distinct from Classes (which is your subject-tracking
/// hub) — this is a free-form study hub. Type anything you want to learn or
/// your own example problem, not limited to a class's preset topics, or
/// jump back into a recent session.
class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  final _queryController = TextEditingController();
  List<RecentEntry> _recents = [];

  @override
  void initState() {
    super.initState();
    _loadRecents();
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _loadRecents() async {
    final storage = await StorageService.instance();
    if (!mounted) return;
    setState(() => _recents = RecentsStore.load(storage));
  }

  void _study(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final adHoc = SchoolClass(
      'ME',
      'Study',
      trimmed,
      '',
      0,
      Icons.auto_awesome,
      LI.accent,
      [trimmed],
    );
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => ClassDetailScreen(schoolClass: adHoc)))
        .then((_) => _loadRecents());
  }

  void _openRecent(RecentEntry entry) {
    final real = MockData.classes.where((c) => c.tag == entry.tag);
    final schoolClass = real.isNotEmpty
        ? real.first
        : SchoolClass('ME', entry.name, entry.course, '', 0, entry.icon, entry.color, [entry.topic]);
    Navigator.of(context)
        .push(MaterialPageRoute(
          builder: (_) => ClassDetailScreen(
            schoolClass: schoolClass,
            initialTopic: entry.topic,
            initialModeIndex: entry.modeIndex,
          ),
        ))
        .then((_) => _loadRecents());
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 110),
      children: [
        const ScreenHeader('Learn', subtitle: 'Ask about anything — your call, your example'),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: LI.card(radius: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome, size: 16, color: LI.accent),
                  const SizedBox(width: 8),
                  Text('What do you want to learn?', style: LI.text(13, w: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: LI.surfaceAlt,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: TextField(
                  controller: _queryController,
                  style: LI.text(13.5),
                  decoration: InputDecoration.collapsed(
                    hintText: 'e.g. "the quadratic formula" or your own problem…',
                    hintStyle: LI.text(13.5, c: LI.inkA(0.4)),
                  ),
                  onSubmitted: _study,
                ),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => _study(_queryController.text),
                child: Container(
                  height: 42,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: LI.accent, borderRadius: BorderRadius.circular(13)),
                  child: Text('Start studying', style: LI.text(13.5, w: FontWeight.w700, c: Colors.white)),
                ),
              ),
            ],
          ),
        ),
        if (_recents.isNotEmpty) ...[
          const SizedBox(height: 20),
          const SectionTitle('Continue where you left off'),
          const SizedBox(height: 10),
          for (final entry in _recents) ...[
            _RecentRow(entry: entry, onTap: () => _openRecent(entry)),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.entry, required this.onTap});
  final RecentEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
              decoration: BoxDecoration(
                color: entry.color.withAlpha(33),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(entry.icon, size: 18, color: entry.color),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.topic,
                      overflow: TextOverflow.ellipsis, style: LI.text(13.5, w: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${entry.name} · ${entry.modeLabel}',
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
}
