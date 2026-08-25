import 'package:flutter/material.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ScansScreen extends StatefulWidget {
  const ScansScreen({super.key, required this.onScan});
  final VoidCallback onScan;

  @override
  State<ScansScreen> createState() => _ScansScreenState();
}

class _ScansScreenState extends State<ScansScreen> {
  String _filter = 'All';

  static const _filters = ['All', 'PDFs', 'Photos', 'Pasted'];
  static const _kindOf = {
    'PDFs': ScanKind.pdf,
    'Photos': ScanKind.photo,
    'Pasted': ScanKind.text,
  };

  List<ScanItem> _apply(List<ScanItem> list) =>
      _filter == 'All' ? list : list.where((s) => s.kind == _kindOf[_filter]).toList();

  @override
  Widget build(BuildContext context) {
    final today = _apply(MockData.scansToday);
    final earlier = _apply(MockData.scansEarlier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 110),
      children: [
        ScreenHeader(
          'Scans',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: LI.accentA(0.13),
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text('22 files', style: LI.text(11.5, w: FontWeight.w700, c: LI.accent)),
          ),
        ),
        const SizedBox(height: 16),
        const SearchBarStub('Search scans and uploads'),
        const SizedBox(height: 14),
        SizedBox(
          height: 32,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => Pill(
              _filters[i],
              selected: _filter == _filters[i],
              onTap: () => setState(() => _filter = _filters[i]),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (today.isNotEmpty) ...[
          const SectionTitle('Today'),
          const SizedBox(height: 10),
          for (final s in today) ...[_ScanRow(s), const SizedBox(height: 10)],
        ],
        if (earlier.isNotEmpty) ...[
          const SizedBox(height: 4),
          const SectionTitle('Earlier this week'),
          const SizedBox(height: 10),
          for (final s in earlier) ...[_ScanRow(s), const SizedBox(height: 10)],
        ],
        if (today.isEmpty && earlier.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Center(
              child: Text('Nothing here yet', style: LI.text(13, c: LI.inkA(0.5))),
            ),
          ),
        const SizedBox(height: 6),
        DashedAction(
          label: 'Scan or upload something new',
          icon: Icons.add_rounded,
          accent: true,
          onTap: widget.onScan,
        ),
      ],
    );
  }
}

class _ScanRow extends StatelessWidget {
  const _ScanRow(this.item);
  final ScanItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: LI.card(),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Container(
              width: 44,
              height: 52,
              decoration: BoxDecoration(
                color: LI.thumb,
                border: Border.all(color: LI.border),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Icon(
                        item.kind == ScanKind.photo
                            ? Icons.image_outlined
                            : Icons.description_outlined,
                        size: 18,
                        color: LI.inkA(0.45),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      color: item.kind.badge,
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      alignment: Alignment.center,
                      child: Text(
                        item.kind.label,
                        style: LI.text(8, w: FontWeight.w800, c: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title,
                    overflow: TextOverflow.ellipsis, style: LI.text(13.5, w: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(item.meta, style: LI.text(11.5, c: LI.inkA(0.54))),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(color: item.statusColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    Text(item.status,
                        style: LI.text(11, w: FontWeight.w700, c: item.statusColor)),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 20, color: LI.inkA(0.4)),
        ],
      ),
    );
  }
}
