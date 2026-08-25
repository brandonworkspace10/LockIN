import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../theme.dart';

enum ScanOutcome { lockIn, save }

enum _Phase { idle, reading, result }

/// Camera shell. Live preview via the `camera` package, with a photo-library
/// fallback (image_picker) for devices/simulators without a real camera.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  _Phase _phase = _Phase.idle;
  String _mode = 'Photo';
  Timer? _timer;

  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;
  bool _flashOn = false;
  bool _cameraStarting = true;
  String? _cameraError;
  String? _capturedImagePath;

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
    _timer?.cancel();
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
      _startReading(file.path);
    } catch (e) {
      setState(() => _cameraError = _friendlyError(e));
    }
  }

  Future<void> _pickFromGallery() async {
    final picked =
        await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (picked == null) return;
    _startReading(picked.path);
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

  /// Real capture (or gallery pick) landed — hand off to the (stubbed) OCR
  /// step. Swap this timer for the real upload + AI solve call.
  void _startReading(String path) {
    setState(() {
      _capturedImagePath = path;
      _phase = _Phase.reading;
    });
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _phase = _Phase.result);
    });
  }

  void _retake() {
    _timer?.cancel();
    setState(() {
      _phase = _Phase.idle;
      _capturedImagePath = null;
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
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: _Viewfinder(
                  phase: _phase,
                  controller: _controller,
                  starting: _cameraStarting,
                  error: _cameraError,
                  capturedImagePath: _capturedImagePath,
                  onLockIn: () => Navigator.of(context).pop(ScanOutcome.lockIn),
                  onSave: () => Navigator.of(context).pop(ScanOutcome.save),
                  onRetake: _retake,
                  onUsePhotos: _pickFromGallery,
                ),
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
                  _SquareButton(icon: Icons.photo_outlined, onTap: _pickFromGallery),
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
                  _SquareButton(
                    icon: Icons.flip_camera_ios_outlined,
                    onTap: _cameras.length > 1 ? _flipCamera : null,
                  ),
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
  const _Viewfinder({
    required this.phase,
    required this.controller,
    required this.starting,
    required this.error,
    required this.capturedImagePath,
    required this.onLockIn,
    required this.onSave,
    required this.onRetake,
    required this.onUsePhotos,
  });

  final _Phase phase;
  final CameraController? controller;
  final bool starting;
  final String? error;
  final String? capturedImagePath;
  final VoidCallback onLockIn;
  final VoidCallback onSave;
  final VoidCallback onRetake;
  final VoidCallback onUsePhotos;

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
        fit: StackFit.expand,
        children: [
          _background(),
          const Positioned(top: 16, left: 16, child: _Corner(topLeft: true)),
          const Positioned(top: 16, right: 16, child: _Corner(topRight: true)),
          const Positioned(bottom: 16, left: 16, child: _Corner(bottomLeft: true)),
          const Positioned(bottom: 16, right: 16, child: _Corner(bottomRight: true)),
          if (phase == _Phase.idle && capturedImagePath == null && error == null)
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
          if (phase == _Phase.idle && error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.videocam_off_outlined, size: 30, color: LI.inkA(0.4)),
                    const SizedBox(height: 12),
                    Text(error!,
                        textAlign: TextAlign.center,
                        style: LI.text(13, w: FontWeight.w600, c: LI.inkA(0.55), h: 1.45)),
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
                  Text('Reading your page…',
                      style: LI.text(13.5, w: FontWeight.w700, c: Colors.white)),
                ],
              ),
            ),
          if (phase == _Phase.result)
            Positioned(
              left: 16,
              right: 16,
              top: 16,
              child: GestureDetector(
                onTap: onRetake,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(140),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.refresh_rounded, size: 14, color: Colors.white),
                      const SizedBox(width: 6),
                      Text('Retake', style: LI.text(11.5, w: FontWeight.w700, c: Colors.white)),
                    ],
                  ),
                ),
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

  Widget _background() {
    // A real capture or gallery pick takes over the frame once we have one.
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
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: LI.accent),
        ),
      );
    }
    return const SizedBox.shrink();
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
          color: active ? LI.accent : LI.surface,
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
          color: LI.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: LI.borderStrong),
        ),
        child: Icon(icon, size: 19, color: onTap == null ? LI.inkA(0.25) : LI.inkA(0.65)),
      ),
    );
  }
}
