import 'package:flutter/material.dart';
import 'services/ai_service.dart';
import 'theme.dart';

class SchoolClass {
  const SchoolClass(this.tag, this.name, this.course, this.icon, this.color);
  final String tag;
  final String name; // subject overview, e.g. "Math"
  final String course; // the actual class, e.g. "Algebra II"
  final IconData icon;
  final Color color;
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

/// A solved scan filed under a class — the persisted record behind
/// "scan a math problem, it lands in Math".
class ScanRecord {
  const ScanRecord({
    required this.id,
    required this.classTag,
    required this.result,
    required this.timestamp,
  });

  final String id;
  final String classTag;
  final ScanSolveResult result;
  final int timestamp;

  factory ScanRecord.fromJson(Map<String, dynamic> json) => ScanRecord(
        id: json['id'] as String,
        classTag: json['classTag'] as String,
        result: ScanSolveResult.fromJson(json['result'] as Map<String, dynamic>),
        timestamp: json['timestamp'] as int,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'classTag': classTag,
        'result': result.toJson(),
        'timestamp': timestamp,
      };
}

/// Mock content — swap for real repositories/API later.
class MockData {
  static const classes = <SchoolClass>[
    SchoolClass('MA', 'Math', 'Algebra II', Icons.functions_rounded, LI.accent),
    SchoolClass('SC', 'Science', 'Chemistry', Icons.science_rounded, LI.violet),
    SchoolClass('HI', 'History', 'US History', Icons.account_balance_rounded, LI.amber),
    SchoolClass('EN', 'English', 'English Lit', Icons.menu_book_rounded, LI.green),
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

  /// Matches a free-text AI-reported subject (e.g. "Algebra II", "Cell
  /// Biology") to one of the four fixed classes, keyword-first. Falls back
  /// to Math so a scan always lands somewhere instead of getting lost.
  static SchoolClass matchClass(String subject) {
    final s = subject.toLowerCase();
    bool has(List<String> words) => words.any(s.contains);

    if (has(['math', 'algebra', 'geometry', 'calculus', 'trig', 'statistics'])) {
      return classes[0];
    }
    if (has(['science', 'chemistry', 'biology', 'physics', 'chem', 'bio'])) {
      return classes[1];
    }
    if (has(['history', 'social studies', 'civics', 'government', 'geography'])) {
      return classes[2];
    }
    if (has(['english', 'literature', 'language arts', 'writing', 'reading', 'lit'])) {
      return classes[3];
    }
    return classes[0];
  }
}
