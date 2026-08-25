import 'package:flutter/material.dart';
import '../theme.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: Text(text, style: LI.text(13, w: FontWeight.w700))),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class ScreenHeader extends StatelessWidget {
  const ScreenHeader(this.title, {super.key, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: LI.display(27)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: LI.text(12.5, c: LI.inkA(0.56))),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.selected = false, this.onTap, this.color});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? LI.accent;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accent : LI.surface,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: selected ? accent : LI.border),
        ),
        child: Text(
          label,
          style: LI.text(12.5,
              w: FontWeight.w700, c: selected ? Colors.white : LI.inkA(0.66)),
        ),
      ),
    );
  }
}

class SearchBarStub extends StatelessWidget {
  const SearchBarStub(this.hint, {super.key});
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: LI.card(radius: 14),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 18, color: LI.inkA(0.5)),
          const SizedBox(width: 10),
          Text(hint, style: LI.text(13.5, c: LI.inkA(0.5))),
        ],
      ),
    );
  }
}

class DashedAction extends StatelessWidget {
  const DashedAction({super.key, required this.label, required this.icon, this.onTap, this.accent = false});
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final c = accent ? LI.accent : LI.inkA(0.6);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent ? LI.accentA(0.5) : LI.inkA(0.22)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: accent ? LI.accent : LI.inkA(0.5)),
            const SizedBox(width: 9),
            Text(label, style: LI.text(13.5, w: FontWeight.w700, c: c)),
          ],
        ),
      ),
    );
  }
}
