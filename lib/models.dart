import 'package:flutter/material.dart';
import 'theme.dart';

class SchoolClass {
  const SchoolClass(this.tag, this.name, this.meta, this.progress);
  final String tag;
  final String name;
  final String meta;
  final double progress; // 0..1
}

enum ScanKind { pdf, photo, text }

extension ScanKindX on ScanKind {
  String get label => switch (this) {
        ScanKind.pdf => 'PDF',
        ScanKind.photo => 'PHOTO',
        ScanKind.text => 'TEXT',
      };

  Color get badge => switch (this) {
        ScanKind.pdf => LI.accentDeep,
        ScanKind.photo => LI.violet,
        ScanKind.text => LI.ink,
      };
}

class ScanItem {
  const ScanItem({
    required this.title,
    required this.meta,
    required this.kind,
    required this.status,
    required this.statusColor,
  });
  final String title;
  final String meta;
  final ScanKind kind;
  final String status;
  final Color statusColor;
}

class Flashcard {
  const Flashcard(this.source, this.front, this.back);
  final String source;
  final String front;
  final String back;
}

class SolveStep {
  const SolveStep(this.n, this.title, this.body);
  final String n;
  final String title;
  final String body;
}

/// Mock content — swap for real repositories/API later.
class MockData {
  static const classes = <SchoolClass>[
    SchoolClass('A2', 'Algebra II', 'Period 3 · 8 scans · 42 cards', 0.68),
    SchoolClass('CH', 'Chemistry', 'Period 5 · 5 scans · 30 cards', 0.41),
    SchoolClass('US', 'US History', 'Period 1 · 6 scans · 24 cards', 0.25),
    SchoolClass('EL', 'English Lit', 'Period 6 · 3 scans · 18 cards', 0.80),
  ];

  static const scansToday = <ScanItem>[
    ScanItem(
      title: 'Worksheet 7 — Quadratics',
      meta: 'Algebra II · photo · 2h ago',
      kind: ScanKind.photo,
      status: 'Solved · 6 problems',
      statusColor: LI.green,
    ),
    ScanItem(
      title: 'Lab safety handout.pdf',
      meta: 'Chemistry · 4 pages · 5h ago',
      kind: ScanKind.pdf,
      status: '12 cards made',
      statusColor: LI.green,
    ),
  ];

  static const scansEarlier = <ScanItem>[
    ScanItem(
      title: 'Cell respiration notes.pdf',
      meta: 'Chemistry · 12 pages · Mon',
      kind: ScanKind.pdf,
      status: '18 cards made',
      statusColor: LI.green,
    ),
    ScanItem(
      title: 'Essay prompt — The Crucible',
      meta: 'English Lit · pasted · Mon',
      kind: ScanKind.text,
      status: 'Outline ready',
      statusColor: LI.green,
    ),
    ScanItem(
      title: 'Reconstruction timeline',
      meta: 'US History · photo · Sun',
      kind: ScanKind.photo,
      status: 'Needs review',
      statusColor: LI.amber,
    ),
  ];

  static const cards = <Flashcard>[
    Flashcard('Worksheet 7 · Algebra II', 'What does the discriminant tell you?',
        'b² − 4ac. Positive → two real roots, zero → one, negative → none.'),
    Flashcard('Bio notes · Chapter 4', 'Write the balanced photosynthesis equation.',
        '6CO₂ + 6H₂O + light → C₆H₁₂O₆ + 6O₂'),
    Flashcard('US History · Unit 3', 'Who wrote the Federalist Papers?',
        'Hamilton, Madison and Jay — 1787–88, arguing for ratification.'),
  ];

  static const steps = <SolveStep>[
    SolveStep('01', 'Divide everything by 2', 'x² − 4x + 3 = 0 — smaller numbers, same roots.'),
    SolveStep('02', 'Factor the left side',
        '(x − 1)(x − 3) = 0 — two numbers that multiply to 3 and add to −4.'),
    SolveStep('03', 'Solve each factor', 'x = 1 or x = 3. Plug both back in to check.'),
  ];
}
