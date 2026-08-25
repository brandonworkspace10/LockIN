import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/ai_service.dart';
import '../theme.dart';

enum ScanOutcome { lockIn, save }

enum _Phase { idle, reading, result }

/// Full-bleed camera shell. Live preview via the `camera` package fills the
/// whole screen behind a floating top bar, frame guide, and bottom controls
/// — with a photo-library fallback (image_picker) for devices/simulators
/// without a real camera.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  _Phase _phase = _Phase.idle;
  String _mode = 'Photo';
  final _ai = AiService();

  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;
  bool _flashOn = false;
  bool _cameraStarting = true;
  String? _cameraError;
  String? _capturedImagePath;
  ScanSolveResult? _result;

  static const _modes = ['Photo', 'PDF', 'Paste', 'Assignment'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setUpCamera();
  }

  Future<void> _setUpCamera() async {
    setState(() {
      _cameraStarting = true;
      _cameraError = null;
    });
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _cameraStarting = false;
          _cameraError = 'No camera found on this device.';
        });
        return;
      }
      _cameras = cameras;
      final backIndex =
          cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      _cameraIndex = backIndex >= 0 ? backIndex : 0;
      await _openCamera(_cameras[_cameraIndex]);
    } catch (e) {
      setState(() {
        _cameraStarting = false;
        _cameraError = _friendlyError(e);
      });
    }
  }

  Future<void> _openCamera(CameraDescription description) async {
    final previous = _controller;
    _controller = null;
    final controller = CameraController(
      description,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await controller.initialize();
      await previous?.dispose();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _cameraStarting = false;
        _cameraError = null;
      });
    } catch (e) {
      await previous?.dispose();
      if (!mounted) return;
      setState(() {
        _cameraStarting = false;
        _cameraError = _friendlyError(e);
      });
    }
  }

  String _friendlyError(Object e) {
    if (e is CameraException) {
      switch (e.code) {
        case 'CameraAccessDenied':
        case 'CameraAccessDeniedWithoutPrompt':
        case 'CameraAccessRestricted':
          return 'Camera access is off. Enable it in Settings, or use Photos instead.';
        default:
          return 'Camera unavailable. Use Photos instead.';
      }
    }
    return 'Camera unavailable on this device. Use Photos instead.';
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _openCamera(_cameras[_cameraIndex]);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _shoot() async {
    if (_phase != _Phase.idle) return;
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      return _pickFromGallery();
    }
    try {
      final file = await controller.takePicture();
      _solve(file.path);
    } catch (e) {
      setState(() => _cameraError = _friendlyError(e));
    }
  }

  Future<void> _pickFromGallery() async {
    final picked =
        await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (picked == null) return;
    _solve(picked.path);
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final next = !_flashOn;
    try {
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      setState(() => _flashOn = next);
    } catch (_) {
      // Some simulators/devices don't support torch mode — ignore.
    }
  }

  Future<void> _flipCamera() async {
    if (_cameras.length < 2) return;
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    setState(() => _cameraStarting = true);
    await _openCamera(_cameras[_cameraIndex]);
  }

  /// Real capture (or gallery pick) landed — send it to Claude for OCR +
  /// step-by-step solving.
  Future<void> _solve(String path) async {
    setState(() {
      _capturedImagePath = path;
      _phase = _Phase.reading;
      _result = null;
    });
    try {
      final result = await _ai.solve(File(path));
      if (!mounted) return;
      setState(() {
        _result = result;
        _phase = _Phase.result;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _phase = _Phase.idle);
      final message = e is AiServiceException ? e.message : "Couldn't read that page.";
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _retake() {
    setState(() {
      _phase = _Phase.idle;
      _capturedImagePath = null;
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-bleed: live camera / captured image / loading / error.
          _CameraBackground(
            controller: _controller,
            starting: _cameraStarting,
            error: _cameraError,
            capturedImagePath: _capturedImagePath,
          ),
          SafeArea(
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
                        child: Center(
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: LI.surface.withAlpha(230),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text('Scan',
                                style: LI.text(13.5, w: FontWeight.w700)),
                          ),
                        ),
                      ),
                      _CircleButton(
                        icon: _flashOn ? Icons.bolt_rounded : Icons.bolt_outlined,
                        active: _flashOn,
                        onTap: _toggleFlash,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_capturedImagePath == null && _cameraError == null)
                          const _FrameGuide(),
                        Center(
                          child: _CenterStatus(
                            phase: _phase,
                            error: _cameraError,
                            hasImage: _capturedImagePath != null,
                            onUsePhotos: _pickFromGallery,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_phase == _Phase.result && _result != null)
                  _ResultCard(
                    result: _result!,
                    onRetake: _retake,
                    onLockIn: () => Navigator.of(context).pop(ScanOutcome.lockIn),
                    onSave: () => Navigator.of(context).pop(ScanOutcome.save),
                  )
                else
                  _BottomControls(
                    modes: _modes,
                    selectedMode: _mode,
                    onModeSelected: (m) => setState(() => _mode = m),
                    onGallery: _pickFromGallery,
                    onShoot: _shoot,
                    onFlip: _cameras.length > 1 ? _flipCamera : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraBackground extends StatelessWidget {
  const _CameraBackground({
    required this.controller,
    required this.starting,
    required this.error,
    required this.capturedImagePath,
  });

  final CameraController? controller;
  final bool starting;
  final String? error;
  final String? capturedImagePath;

  @override
  Widget build(BuildContext context) {
    if (capturedImagePath != null) {
      return Image.file(File(capturedImagePath!), fit: BoxFit.cover);
    }
    final c = controller;
    if (c != null && c.value.isInitialized) {
      final size = c.value.previewSize;
      final previewW = size?.height ?? 1;
      final previewH = size?.width ?? 1;
      return ColoredBox(
        color: Colors.black,
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: previewW,
            height: previewH,
            child: CameraPreview(c),
          ),
        ),
      );
    }
    if (starting && error == null) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: LI.accent),
          ),
        ),
      );
    }
    return const ColoredBox(color: Colors.black);
  }
}

class _FrameGuide extends StatelessWidget {
  const _FrameGuide();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        Positioned(top: 0, left: 0, child: _Corner(topLeft: true)),
        Positioned(top: 0, right: 0, child: _Corner(topRight: true)),
        Positioned(bottom: 0, left: 0, child: _Corner(bottomLeft: true)),
        Positioned(bottom: 0, right: 0, child: _Corner(bottomRight: true)),
      ],
    );
  }
}

class _CenterStatus extends StatelessWidget {
  const _CenterStatus({
    required this.phase,
    required this.error,
    required this.hasImage,
    required this.onUsePhotos,
  });

  final _Phase phase;
  final String? error;
  final bool hasImage;
  final VoidCallback onUsePhotos;

  @override
  Widget build(BuildContext context) {
    if (phase == _Phase.reading) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.6, color: LI.accent),
          ),
          const SizedBox(height: 14),
          Text('Reading your page…',
              style: LI.text(13.5, w: FontWeight.w700, c: Colors.white)),
        ],
      );
    }
    if (phase == _Phase.idle && error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.videocam_off_outlined, size: 30, color: Colors.white70),
            const SizedBox(height: 12),
            Text(error!,
                textAlign: TextAlign.center,
                style: LI.text(13, w: FontWeight.w600, c: Colors.white, h: 1.45)),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: onUsePhotos,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: LI.accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('Choose from Photos',
                    style: LI.text(13, w: FontWeight.w700, c: Colors.white)),
              ),
            ),
          ],
        ),
      );
    }
    if (phase == _Phase.idle && !hasImage) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.description_outlined, size: 34, color: Colors.white70),
            const SizedBox(height: 12),
            Text(
              'Fit the whole page in frame — homework, a worksheet, or a question.',
              textAlign: TextAlign.center,
              style: LI.text(13, w: FontWeight.w600, c: Colors.white, h: 1.45),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.onRetake,
    required this.onLockIn,
    required this.onSave,
  });

  final ScanSolveResult result;
  final VoidCallback onRetake;
  final VoidCallback onLockIn;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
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
                Expanded(
                  child: Text(
                    '${result.problems.length} '
                    '${result.problems.length == 1 ? 'problem' : 'problems'} found',
                    style: LI.text(12.5, w: FontWeight.w700, c: LI.accent),
                  ),
                ),
                GestureDetector(
                  onTap: onRetake,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.refresh_rounded, size: 14, color: LI.inkA(0.5)),
                      const SizedBox(width: 4),
                      Text('Retake', style: LI.text(11.5, w: FontWeight.w700, c: LI.inkA(0.5))),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('${result.subject} · ${result.title}',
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
    );
  }
}

class _BottomControls extends StatelessWidget {
  const _BottomControls({
    required this.modes,
    required this.selectedMode,
    required this.onModeSelected,
    required this.onGallery,
    required this.onShoot,
    required this.onFlip,
  });

  final List<String> modes;
  final String selectedMode;
  final ValueChanged<String> onModeSelected;
  final VoidCallback onGallery;
  final VoidCallback onShoot;
  final VoidCallback? onFlip;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Wrap(
            spacing: 10,
            children: [
              for (final m in modes)
                GestureDetector(
                  onTap: () => onModeSelected(m),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                    decoration: BoxDecoration(
                      color: selectedMode == m ? LI.accent : LI.surface,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                          color: selectedMode == m ? LI.accent : LI.border),
                    ),
                    child: Text(
                      m,
                      style: LI.text(12.5,
                          w: FontWeight.w700,
                          c: selectedMode == m ? Colors.white : LI.inkA(0.66)),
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
              _SquareButton(icon: Icons.photo_outlined, onTap: onGallery),
              GestureDetector(
                onTap: onShoot,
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
                            color: LI.accentA(0.3), blurRadius: 22, offset: const Offset(0, 8)),
                      ],
                    ),
                  ),
                ),
              ),
              _SquareButton(icon: Icons.flip_camera_ios_outlined, onTap: onFlip),
            ],
          ),
        ),
      ],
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
  const _CircleButton({required this.icon, this.onTap, this.active = false});
  final IconData icon;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: active ? LI.accent : LI.surface.withAlpha(230),
          shape: BoxShape.circle,
          border: Border.all(color: active ? LI.accent : LI.border),
        ),
        child: Icon(icon, size: 18, color: active ? Colors.white : LI.ink),
      ),
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({required this.icon, this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: LI.surface.withAlpha(230),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: LI.borderStrong),
        ),
        child: Icon(icon, size: 19, color: onTap == null ? LI.inkA(0.25) : LI.inkA(0.65)),
      ),
    );
  }
}
