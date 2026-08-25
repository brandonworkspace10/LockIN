import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';

enum ScanOutcome { lockIn, save }

enum _Phase { idle, reading, result }

/// Camera shell. The viewfinder is a placeholder — drop in the `camera`
/// package (or `image_picker`) here and keep the same phase machine.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  _Phase _phase = _Phase.idle;
  String _mode = 'Photo';
  Timer? _timer;

  static const _modes = ['Photo', 'PDF', 'Paste', 'Assignment'];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _shoot() {
    if (_phase == _Phase.result) return;
    setState(() => _phase = _Phase.reading);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _phase = _Phase.result);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8EAE5),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
              child: Row(
                children: [
                  _CircleButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text('Scan',
                        textAlign: TextAlign.center,
                        style: LI.text(13.5, w: FontWeight.w700)),
                  ),
                  const _CircleButton(icon: Icons.bolt_outlined),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: _Viewfinder(phase: _phase, onLockIn: () {
                  Navigator.of(context).pop(ScanOutcome.lockIn);
                }, onSave: () {
                  Navigator.of(context).pop(ScanOutcome.save);
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Wrap(
                spacing: 10,
                children: [
                  for (final m in _modes)
                    GestureDetector(
                      onTap: () => setState(() => _mode = m),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                        decoration: BoxDecoration(
                          color: _mode == m ? LI.accent : LI.surface,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: _mode == m ? LI.accent : LI.border),
                        ),
                        child: Text(
                          m,
                          style: LI.text(12.5,
                              w: FontWeight.w700,
                              c: _mode == m ? Colors.white : LI.inkA(0.66)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(34, 4, 34, 22),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _SquareButton(icon: Icons.photo_outlined),
                  GestureDetector(
                    onTap: _shoot,
                    child: Container(
                      width: 74,
                      height: 74,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: LI.accentA(0.45), width: 3),
                      ),
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: LI.accent,
                          boxShadow: [
                            BoxShadow(
                                color: LI.accentA(0.3),
                                blurRadius: 22,
                                offset: const Offset(0, 8)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const _SquareButton(icon: Icons.flip_camera_ios_outlined),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Viewfinder extends StatelessWidget {
  const _Viewfinder({required this.phase, required this.onLockIn, required this.onSave});
  final _Phase phase;
  final VoidCallback onLockIn;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEFF1EC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LI.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned(top: 16, left: 16, child: _Corner(topLeft: true)),
          const Positioned(top: 16, right: 16, child: _Corner(topRight: true)),
          const Positioned(bottom: 16, left: 16, child: _Corner(bottomLeft: true)),
          const Positioned(bottom: 16, right: 16, child: _Corner(bottomRight: true)),
          if (phase == _Phase.idle)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 34),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.description_outlined, size: 34, color: LI.inkA(0.35)),
                    const SizedBox(height: 12),
                    Text(
                      'Fit the whole page in frame — homework, a worksheet, or a question.',
                      textAlign: TextAlign.center,
                      style: LI.text(13, w: FontWeight.w600, c: LI.inkA(0.5), h: 1.45),
                    ),
                  ],
                ),
              ),
            ),
          if (phase == _Phase.reading)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(strokeWidth: 2.6, color: LI.accent),
                  ),
                  const SizedBox(height: 14),
                  Text('Reading your page…', style: LI.text(13.5, w: FontWeight.w700)),
                ],
              ),
            ),
          if (phase == _Phase.result)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: LI.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: LI.accentA(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.auto_awesome, size: 15, color: LI.accent),
                        const SizedBox(width: 8),
                        Text('6 problems found',
                            style: LI.text(12.5, w: FontWeight.w700, c: LI.accent)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('Algebra II · Worksheet 7 — quadratics and factoring.',
                        style: LI.text(12.5, c: LI.inkA(0.6), h: 1.45)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 14,
                          child: GestureDetector(
                            onTap: onLockIn,
                            child: Container(
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: LI.accent,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Text('Lock in',
                                  style: LI.text(13.5, w: FontWeight.w700, c: Colors.white)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          flex: 10,
                          child: GestureDetector(
                            onTap: onSave,
                            child: Container(
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: LI.inkA(0.05),
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(color: LI.borderStrong),
                              ),
                              child: Text('Save', style: LI.text(13.5, w: FontWeight.w700)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  const _Corner({
    this.topLeft = false,
    this.topRight = false,
    this.bottomLeft = false,
    this.bottomRight = false,
  });

  final bool topLeft;
  final bool topRight;
  final bool bottomLeft;
  final bool bottomRight;

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: LI.accent, width: 2.5);
    return SizedBox(
      width: 34,
      height: 34,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: (topLeft || topRight) ? side : BorderSide.none,
            bottom: (bottomLeft || bottomRight) ? side : BorderSide.none,
            left: (topLeft || bottomLeft) ? side : BorderSide.none,
            right: (topRight || bottomRight) ? side : BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: LI.surface,
          shape: BoxShape.circle,
          border: Border.all(color: LI.border),
        ),
        child: Icon(icon, size: 18, color: LI.ink),
      ),
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: LI.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LI.borderStrong),
      ),
      child: Icon(icon, size: 19, color: LI.inkA(0.65)),
    );
  }
}
