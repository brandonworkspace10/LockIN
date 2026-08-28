import 'package:flutter/material.dart';
import 'theme.dart';
import 'screens/classes_screen.dart';
import 'screens/learn_screen.dart';
import 'screens/scans_screen.dart';
import 'screens/voice_screen.dart';
import 'screens/scan_screen.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.instance();
  runApp(const LockedInApp());
}

class LockedInApp extends StatelessWidget {
  const LockedInApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Locked In',
      debugShowCheckedModeBanner: false,
      theme: LI.theme(),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  void _goTo(int i) => setState(() => _tab = i);

  Future<void> _openScanner() async {
    final classTag = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ScanScreen(), fullscreenDialog: true),
    );
    if (!mounted || classTag == null) return;
    _goTo(0); // Classes tab — confirms where the scan landed
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LI.bg,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tab,
          children: [
            const ClassesScreen(),
            const LearnScreen(),
            ScansScreen(onScan: _openScanner),
            const VoiceScreen(),
          ],
        ),
      ),
      bottomNavigationBar: _BottomBar(
        index: _tab,
        onSelect: _goTo,
        onScan: _openScanner,
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onSelect, required this.onScan});

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).padding.bottom;
    return SizedBox(
      height: 64 + 26 + inset,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: 64 + inset,
              padding: EdgeInsets.only(bottom: inset),
              decoration: BoxDecoration(
                color: LI.bg.withAlpha(245),
                border: Border(top: BorderSide(color: LI.border)),
              ),
              child: Row(
                children: [
                  _NavItem(
                    icon: Icons.layers_outlined,
                    label: 'Classes',
                    active: index == 0,
                    onTap: () => onSelect(0),
                  ),
                  _NavItem(
                    icon: Icons.menu_book_outlined,
                    label: 'Learn',
                    active: index == 1,
                    onTap: () => onSelect(1),
                  ),
                  const Spacer(),
                  _NavItem(
                    icon: Icons.photo_library_outlined,
                    label: 'Scans',
                    active: index == 2,
                    onTap: () => onSelect(2),
                  ),
                  _NavItem(
                    icon: Icons.mic_none_rounded,
                    label: 'Voice',
                    active: index == 3,
                    onTap: () => onSelect(3),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 32 + inset,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: onScan,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: LI.accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: LI.bg, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: LI.accentA(0.35),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.photo_camera_outlined, color: Colors.white, size: 26),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = active ? LI.accent : LI.inkA(0.45);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 23, color: c),
            const SizedBox(height: 4),
            Text(label, style: LI.text(10, w: FontWeight.w700, c: c)),
          ],
        ),
      ),
    );
  }
}
