import 'dart:io';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/ai_service.dart';
import '../theme.dart';

enum ScanOutcome { lockIn, save }

enum _Phase { idle, reading, result }

/// Surfaces that used to be plain white now carry a soft orange tint, in
/// place of LI.surface, so buttons/cards read as part of this screen rather
/// than generic white chrome floating over the camera.
const _tint = LI.accentSoft;

/// Camera shell for the four scan modes. Photo/Assignment show a full-bleed
/// live camera behind floating glass controls — a right-side mode rail, a
/// quick-ask bar, and the shutter cluster. PDF and Paste replace the camera
/// entirely with an upload panel or a paste-and-ask chat.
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

  final _askController = TextEditingController();
  bool _asking = false;
  String? _lastQuestion;
  String? _lastAnswer;

  static const _modes = ['Photo', 'PDF', 'Paste'];

  bool get _showCamera => _mode == 'Photo';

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
    _askController.dispose();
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

  /// Real capture (or gallery pick) landed — send it to Gemini for OCR +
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
      setState(() {
        _phase = _Phase.idle;
        _capturedImagePath = null;
      });
      _showError(e);
    }
  }

  void _showError(Object e) {
    final message = e is AiServiceException ? e.message : "Couldn't read that page.";
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _retake() {
    setState(() {
      _phase = _Phase.idle;
      _capturedImagePath = null;
      _result = null;
    });
  }

  void _setMode(String mode) {
    if (mode == _mode) return;
    setState(() => _mode = mode);
  }

  Future<void> _askQuestion() async {
    final question = _askController.text.trim();
    if (question.isEmpty || _asking) return;
    setState(() {
      _asking = true;
      _lastQuestion = question;
      _lastAnswer = null;
    });
    _askController.clear();
    try {
      final answer = await _ai.generalChat(history: [ChatTurn(fromUser: true, text: question)]);
      if (!mounted) return;
      setState(() {
        _lastAnswer = answer;
        _asking = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _asking = false);
      _showError(e);
    }
  }

  void _dismissAnswer() => setState(() {
        _lastQuestion = null;
        _lastAnswer = null;
      });

  @override
  Widget build(BuildContext context) {
    void onLockIn() => Navigator.of(context).pop(ScanOutcome.lockIn);
    void onSave() => Navigator.of(context).pop(ScanOutcome.save);

    return Scaffold(
      backgroundColor: _showCamera ? Colors.black : LI.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_showCamera)
            _CameraBackground(
              controller: _controller,
              starting: _cameraStarting,
              error: _cameraError,
              capturedImagePath: _capturedImagePath,
            ),
          SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                      child: Row(
                        children: [
                          _CircleButton(
                            icon: Icons.close_rounded,
                            onTap: () => Navigator.of(context).pop(),
                            glass: _showCamera,
                          ),
                          Expanded(
                            child: Center(
                              child: _showCamera
                                  ? _Glass(
                                      borderRadius: 100,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 7),
                                      child: Text('Scan',
                                          style: LI.text(13.5,
                                              w: FontWeight.w700, c: Colors.white)),
                                    )
                                  : Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: _tint,
                                        borderRadius: BorderRadius.circular(100),
                                      ),
                                      child: Text('Scan', style: LI.text(13.5, w: FontWeight.w700)),
                                    ),
                            ),
                          ),
                          if (_showCamera)
                            _CircleButton(
                              icon: _flashOn ? Icons.bolt_rounded : Icons.bolt_outlined,
                              active: _flashOn,
                              onTap: _toggleFlash,
                              glass: true,
                            )
                          else
                            const SizedBox(width: 36),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: _showCamera
                            ? const EdgeInsets.fromLTRB(20, 10, 68, 10)
                            : const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        child: _showCamera
                            ? Stack(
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
                              )
                            : Column(
                                children: [
                                  _InlineModeRow(
                                    modes: _modes,
                                    selected: _mode,
                                    onSelected: _setMode,
                                  ),
                                  const SizedBox(height: 14),
                                  Expanded(
                                    child: _mode == 'PDF'
                                        ? _DocumentUploadPanel(
                                            ai: _ai,
                                            onLockIn: onLockIn,
                                            onSave: onSave,
                                          )
                                        : _PasteChatPanel(ai: _ai),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    if (_showCamera)
                      if (_phase == _Phase.result && _result != null)
                        _ResultCard(
                          result: _result!,
                          onRetake: _retake,
                          onLockIn: onLockIn,
                          onSave: onSave,
                        )
                      else
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_lastAnswer != null)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                                child: _AskAnswer(
                                  question: _lastQuestion ?? '',
                                  answer: _lastAnswer!,
                                  onDismiss: _dismissAnswer,
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                              child: _AskBar(
                                controller: _askController,
                                asking: _asking,
                                onSubmit: _askQuestion,
                              ),
                            ),
                            _ShutterRow(
                              onGallery: _pickFromGallery,
                              onShoot: _shoot,
                              onFlip: _cameras.length > 1 ? _flipCamera : null,
                            ),
                          ],
                        )
                    else
                      const SizedBox(height: 12),
                  ],
                ),
                if (_showCamera)
                  Positioned(
                    right: 14,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _ModeRail(
                        modes: _modes,
                        selected: _mode,
                        onSelected: _setMode,
                        onLight: false,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Frosted-glass panel: blurs whatever's behind it and tints with a
/// translucent wash + hairline border. Over the dark camera feed that wash
/// is white; over a light, flat background (PDF/Paste modes) [onLight]
/// switches it to a dark wash instead, so the glass edge and its contents
/// stay visible instead of vanishing into a white-on-white blend.
class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    this.borderRadius = 18,
    this.padding,
    this.onLight = false,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool onLight;
  static const _blur = 20.0;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: _blur, sigmaY: _blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: onLight ? LI.ink.withAlpha(20) : Colors.white.withAlpha(46),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: onLight ? LI.inkA(0.16) : Colors.white.withAlpha(90)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Floating vertical mode switcher along the right edge — replaces the old
/// horizontal chip row so it stays out of the way of the camera and works
/// the same in every mode.
class _ModeRail extends StatelessWidget {
  const _ModeRail({
    required this.modes,
    required this.selected,
    required this.onSelected,
    required this.onLight,
  });

  final List<String> modes;
  final String selected;
  final ValueChanged<String> onSelected;
  final bool onLight;

  static const _icons = <String, IconData>{
    'Photo': Icons.photo_camera_outlined,
    'PDF': Icons.picture_as_pdf_outlined,
    'Paste': Icons.content_paste_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return _Glass(
      borderRadius: 100,
      onLight: onLight,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final m in modes) ...[
            Semantics(
              label: m,
              button: true,
              child: _RailButton(
                icon: _icons[m] ?? Icons.circle_outlined,
                active: m == selected,
                onLight: onLight,
                onTap: () => onSelected(m),
              ),
            ),
            if (m != modes.last) const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

/// Compact, non-floating mode switcher for PDF/Paste — those panels have
/// no camera to float glass controls over, so this sits inline at the top
/// instead of overlapping the paste box / chat like the floating rail did.
class _InlineModeRow extends StatelessWidget {
  const _InlineModeRow({required this.modes, required this.selected, required this.onSelected});

  final List<String> modes;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: _tint, borderRadius: BorderRadius.circular(100)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in modes) ...[
              GestureDetector(
                onTap: () => onSelected(m),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: m == selected ? LI.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_ModeRail._icons[m] ?? Icons.circle_outlined,
                          size: 15, color: m == selected ? Colors.white : LI.inkA(0.6)),
                      const SizedBox(width: 6),
                      Text(m,
                          style: LI.text(12.5,
                              w: FontWeight.w700, c: m == selected ? Colors.white : LI.inkA(0.6))),
                    ],
                  ),
                ),
              ),
              if (m != modes.last) const SizedBox(width: 2),
            ],
          ],
        ),
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.icon,
    required this.active,
    required this.onLight,
    required this.onTap,
  });
  final IconData icon;
  final bool active;
  final bool onLight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final inactiveColor = onLight ? LI.inkA(0.6) : Colors.white.withAlpha(220);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? LI.accent : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 19, color: active ? Colors.white : inactiveColor),
      ),
    );
  }
}

/// The quick-ask input bar floating above the shutter row.
class _AskBar extends StatelessWidget {
  const _AskBar({required this.controller, required this.asking, required this.onSubmit});

  final TextEditingController controller;
  final bool asking;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      borderRadius: 100,
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: LI.text(13.5, c: Colors.white),
              decoration: InputDecoration.collapsed(
                hintText: 'Ask a question…',
                hintStyle: LI.text(13.5, c: Colors.white.withAlpha(140)),
              ),
              onSubmitted: (_) => onSubmit(),
            ),
          ),
          GestureDetector(
            onTap: asking ? null : onSubmit,
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: LI.accent, shape: BoxShape.circle),
              child: asking
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.arrow_upward_rounded, size: 18, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// The most recent quick-ask answer, shown as a glass card above the bar.
class _AskAnswer extends StatelessWidget {
  const _AskAnswer({required this.question, required this.answer, required this.onDismiss});

  final String question;
  final String answer;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      borderRadius: 16,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, size: 13, color: Colors.white),
              const SizedBox(width: 6),
              Expanded(
                child: Text(question,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LI.text(11.5, w: FontWeight.w700, c: Colors.white)),
              ),
              GestureDetector(
                onTap: onDismiss,
                child: const Icon(Icons.close_rounded, size: 16, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(answer, style: LI.text(13, c: Colors.white, h: 1.4)),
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
          color: _tint,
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

class _ShutterRow extends StatelessWidget {
  const _ShutterRow({required this.onGallery, required this.onShoot, required this.onFlip});

  final VoidCallback onGallery;
  final VoidCallback onShoot;
  final VoidCallback? onFlip;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
                    BoxShadow(color: LI.accentA(0.3), blurRadius: 22, offset: const Offset(0, 8)),
                  ],
                ),
              ),
            ),
          ),
          _SquareButton(icon: Icons.flip_camera_ios_outlined, onTap: onFlip),
        ],
      ),
    );
  }
}

/// PDF-upload mode: pick a document, solve it, show the same result card.
class _DocumentUploadPanel extends StatefulWidget {
  const _DocumentUploadPanel({required this.ai, required this.onLockIn, required this.onSave});

  final AiService ai;
  final VoidCallback onLockIn;
  final VoidCallback onSave;

  @override
  State<_DocumentUploadPanel> createState() => _DocumentUploadPanelState();
}

class _DocumentUploadPanelState extends State<_DocumentUploadPanel> {
  bool _loading = false;
  String? _fileName;
  ScanSolveResult? _result;

  static const _pdfTypeGroup = XTypeGroup(label: 'PDFs', extensions: ['pdf']);

  Future<void> _pick() async {
    final picked = await openFile(acceptedTypeGroups: [_pdfTypeGroup]);
    if (picked == null) return;
    final path = picked.path;
    setState(() {
      _loading = true;
      _fileName = picked.name;
      _result = null;
    });
    try {
      final result = await widget.ai.solveDocument(File(path));
      if (!mounted) return;
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      final message = e is AiServiceException ? e.message : "Couldn't read that document.";
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _reset() => setState(() {
        _result = null;
        _fileName = null;
      });

  @override
  Widget build(BuildContext context) {
    if (_result != null) {
      return Column(
        children: [
          const Spacer(),
          _ResultCard(
            result: _result!,
            onRetake: _reset,
            onLockIn: widget.onLockIn,
            onSave: widget.onSave,
          ),
        ],
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: LI.accentA(0.16), shape: BoxShape.circle),
              child: const Icon(Icons.picture_as_pdf_outlined, size: 28, color: LI.accentDeep),
            ),
            const SizedBox(height: 16),
            Text(_fileName ?? 'Upload a document',
                textAlign: TextAlign.center, style: LI.display(17)),
            const SizedBox(height: 6),
            Text('A PDF of your homework, worksheet, or notes.',
                textAlign: TextAlign.center, style: LI.text(13, c: LI.inkA(0.55), h: 1.4)),
            const SizedBox(height: 22),
            if (_loading)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.6, color: LI.accent),
              )
            else
              GestureDetector(
                onTap: _pick,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
                  decoration: BoxDecoration(color: LI.accent, borderRadius: BorderRadius.circular(14)),
                  child: Text('Choose PDF', style: LI.text(14, w: FontWeight.w700, c: Colors.white)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Paste-mode chat: paste reference text once, then ask questions about it.
class _PasteChatPanel extends StatefulWidget {
  const _PasteChatPanel({required this.ai});

  final AiService ai;

  @override
  State<_PasteChatPanel> createState() => _PasteChatPanelState();
}

class _PasteChatPanelState extends State<_PasteChatPanel> {
  final _pasteController = TextEditingController();
  final _questionController = TextEditingController();
  final _scrollController = ScrollController();
  String? _referenceText;
  final List<ChatTurn> _turns = [];
  bool _sending = false;

  @override
  void dispose() {
    _pasteController.dispose();
    _questionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _startChat() {
    final text = _pasteController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _referenceText = text;
      _turns.clear();
    });
  }

  Future<void> _ask() async {
    final question = _questionController.text.trim();
    if (question.isEmpty || _sending || _referenceText == null) return;
    setState(() {
      _turns.add(ChatTurn(fromUser: true, text: question));
      _sending = true;
    });
    _questionController.clear();
    _scrollToEnd();
    try {
      final answer =
          await widget.ai.answerAboutText(referenceText: _referenceText!, history: _turns);
      if (!mounted) return;
      setState(() {
        _turns.add(ChatTurn(fromUser: false, text: answer));
        _sending = false;
      });
      _scrollToEnd();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      final message = e is AiServiceException ? e.message : "Couldn't get an answer.";
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_referenceText == null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.content_paste_rounded, size: 30, color: LI.accentDeep),
          const SizedBox(height: 14),
          Text('Paste your homework or notes', style: LI.display(17), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text('Ask questions about it once it\'s in.',
              textAlign: TextAlign.center, style: LI.text(13, c: LI.inkA(0.55))),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: _tint,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: LI.border),
            ),
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _pasteController,
              maxLines: 6,
              minLines: 4,
              style: LI.text(13.5),
              decoration: InputDecoration.collapsed(
                hintText: 'Paste text here…',
                hintStyle: LI.text(13.5, c: LI.inkA(0.4)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: _startChat,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 13),
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: LI.accent, borderRadius: BorderRadius.circular(14)),
              child: Text('Start', style: LI.text(14, w: FontWeight.w700, c: Colors.white)),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: _turns.length + (_sending ? 1 : 0),
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              if (i >= _turns.length) {
                return const Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: LI.accent),
                  ),
                );
              }
              final t = _turns[i];
              return _ChatBubble(text: t.text, mine: t.fromUser);
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _tint,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: LI.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _questionController,
                  style: LI.text(13.5),
                  decoration: InputDecoration.collapsed(
                    hintText: 'Ask a question…',
                    hintStyle: LI.text(13.5, c: LI.inkA(0.4)),
                  ),
                  onSubmitted: (_) => _ask(),
                ),
              ),
              GestureDetector(
                onTap: _sending ? null : _ask,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(color: LI.accent, shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_upward_rounded, size: 18, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.text, required this.mine});
  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: mine ? LI.accentA(0.16) : _tint,
            border: Border.all(color: mine ? LI.accentA(0.3) : LI.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(mine ? 16 : 5),
              bottomRight: Radius.circular(mine ? 5 : 16),
            ),
          ),
          child: Text(text, style: LI.text(13.5, w: mine ? FontWeight.w600 : FontWeight.w500, h: 1.4)),
        ),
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
  const _CircleButton({
    required this.icon,
    this.onTap,
    this.active = false,
    this.glass = false,
  });
  final IconData icon;
  final VoidCallback? onTap;
  final bool active;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    if (glass && !active) {
      return GestureDetector(
        onTap: onTap,
        child: _Glass(
          borderRadius: 18,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 18, color: Colors.white),
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: active ? LI.accent : _tint,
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
      child: _Glass(
        borderRadius: 14,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 19, color: onTap == null ? Colors.white38 : Colors.white),
        ),
      ),
    );
  }
}
