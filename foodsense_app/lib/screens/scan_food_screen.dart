import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../navigation.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

/// Camera screen:
///  1. User previews the viewfinder (a static placeholder image until real camera feed).
///  2. Tapping the shutter picks an image from the camera via [ImagePicker].
///  3. The image is sent to POST /predict via [ApiService].
///  4. On success, navigates to [NutritionResultScreen] with the [NutritionResult].
///  5. On error, shows an inline error banner — the user can retry without leaving the screen.
class ScanFoodScreen extends StatefulWidget {
  const ScanFoodScreen({super.key});

  @override
  State<ScanFoodScreen> createState() => _ScanFoodScreenState();
}

class _ScanFoodScreenState extends State<ScanFoodScreen>
    with SingleTickerProviderStateMixin {
  // ── State ──────────────────────────────────────────────────────────────────
  File?   _pickedImage;    // preview the captured photo
  bool    _analyzing = false;
  String? _error;

  // Scan-line animation
  late AnimationController _scanCtrl;
  late Animation<double>   _scanAnim;

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _scanCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _scanAnim = Tween<double>(begin: 0.08, end: 0.88)
        .animate(CurvedAnimation(parent: _scanCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    super.dispose();
  }

  // ── Camera capture ─────────────────────────────────────────────────────────

  /// Opens the camera (or gallery if [fromGallery] is true),
  /// then immediately sends the image to the API.
  Future<void> _captureAndAnalyse({bool fromGallery = false}) async {
    setState(() { _error = null; });

    // Pick image
    final XFile? xFile = await _picker.pickImage(
      source: fromGallery ? ImageSource.gallery : ImageSource.camera,
      imageQuality: 85, // compress before upload
      maxWidth: 1024,
    );

    if (xFile == null) return; // user cancelled

    final imageFile = File(xFile.path);
    setState(() {
      _pickedImage = imageFile;
      _analyzing   = true;
    });
    _scanCtrl.stop();

    // ── POST /predict ──────────────────────────────────────────────────────
    try {
      final result = await ApiService.instance.predictFromImage(imageFile);

      if (!mounted) return;
      setState(() => _analyzing = false);

      // Navigate to result screen, passing the real NutritionResult
      goToResult(result);
    } on ApiException catch (e) {
      if (!mounted) return;
      final image = _pickedImage;
      //goToDescribe();
      //goToDescribe(image: _pickedImage);
      setState(() {
        _analyzing   = false;
        _error       = e.message;
        _pickedImage = null; // reset preview so user can retake
      });
      Future.microtask(() {
    if (image != null) {
      goToDescribe(image: image);
    }
    }); // restart scan animation
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0d1117),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Background: picked photo or placeholder ────────────────────────
          _pickedImage != null
              ? Image.file(_pickedImage!, fit: BoxFit.cover)
              : Image.network(
            'https://images.unsplash.com/photo-1762398948309-efc21c1f3764'
                '?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=600',
            fit: BoxFit.cover,
            color: Colors.black.withOpacity(0.3),
            colorBlendMode: BlendMode.darken,
            errorBuilder: (_, __, ___) =>
                Container(color: const Color(0xFF1a2030)),
          ),

          // Dark gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.5),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withOpacity(0.7),
                ],
                stops: const [0, 0.35, 0.55, 1.0],
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // ── Top bar ──────────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12),
                  child: Row(
                    children: [
                      _GlassBtn(
                        onTap: goBack,
                        child: const Icon(Icons.arrow_back_rounded,
                            color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('Scan Your Food',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      ),
                      // AI badge
                      Container(
                        height: 34,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.bolt_rounded,
                                color: Colors.white, size: 14),
                            SizedBox(width: 4),
                            Text('ML Ready',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Error banner ─────────────────────────────────────────────
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withOpacity(0.85),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded,
                              color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(_error!,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 13)),
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _error = null),
                            child: const Icon(Icons.close_rounded,
                                color: Colors.white, size: 18),
                          ),
                        ],
                      ),
                    ),
                  ),

                // ── Scan frame ────────────────────────────────────────────────
                Expanded(
                  child: Center(
                    child: SizedBox(
                      width: 220, height: 220,
                      child: Stack(
                        children: [
                          // Corner brackets
                          ..._buildCorners(),
                          // Animated scan line (only when not analyzing)
                          if (!_analyzing && _pickedImage == null)
                            AnimatedBuilder(
                              animation: _scanAnim,
                              builder: (_, __) => Positioned(
                                left: 8, right: 8,
                                top: _scanAnim.value * 200,
                                child: Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                      Colors.transparent,
                                      AppColors.primary,
                                      Colors.transparent,
                                    ]),
                                  ),
                                ),
                              ),
                            ),
                          // Check mark after capture
                          if (_pickedImage != null && !_analyzing)
                            Center(
                              child: Container(
                                width: 60, height: 60,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.9),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 32),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Bottom panel ──────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.88),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32)),
                  ),
                  child: _analyzing
                      ? _AnalyzingView()
                      : _ControlsView(
                    onCapture:  () => _captureAndAnalyse(),
                    onGallery:  () => _captureAndAnalyse(fromGallery: true),
                    onVoice:    goToVoice,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Corner bracket helpers ────────────────────────────────────────────────
  List<Widget> _buildCorners() {
    const s = 32.0; const t = 3.0; const r = 8.0;

    BoxDecoration deco(bool top, bool left) => BoxDecoration(
      border: Border(
        top:    top  ? const BorderSide(color: AppColors.primary, width: t) : BorderSide.none,
        bottom: !top ? const BorderSide(color: AppColors.primary, width: t) : BorderSide.none,
        left:   left ? const BorderSide(color: AppColors.primary, width: t) : BorderSide.none,
        right: !left ? const BorderSide(color: AppColors.primary, width: t) : BorderSide.none,
      ),
      borderRadius: BorderRadius.only(
        topLeft:     (top && left)   ? const Radius.circular(r) : Radius.zero,
        topRight:    (top && !left)  ? const Radius.circular(r) : Radius.zero,
        bottomLeft:  (!top && left)  ? const Radius.circular(r) : Radius.zero,
        bottomRight: (!top && !left) ? const Radius.circular(r) : Radius.zero,
      ),
    );

    return [
      Positioned(top: 0,    left: 0,  child: Container(width: s, height: s, decoration: deco(true, true))),
      Positioned(top: 0,    right: 0, child: Container(width: s, height: s, decoration: deco(true, false))),
      Positioned(bottom: 0, left: 0,  child: Container(width: s, height: s, decoration: deco(false, true))),
      Positioned(bottom: 0, right: 0, child: Container(width: s, height: s, decoration: deco(false, false))),
    ];
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _AnalyzingView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 22, height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                backgroundColor: Colors.white.withOpacity(0.2),
              ),
            ),
            const SizedBox(width: 10),
            const Text('Analysing your food...',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 6),
        const Text('ML is identifying nutritional data',
            style: TextStyle(color: Colors.white54, fontSize: 13)),
      ],
    );
  }
}

class _ControlsView extends StatelessWidget {
  final VoidCallback onCapture;
  final VoidCallback onGallery;
  final VoidCallback onVoice;
  const _ControlsView({
    required this.onCapture,
    required this.onGallery,
    required this.onVoice,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Point camera at your food',
            style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _CamBtn(icon: Icons.photo_library_rounded,
                label: 'Gallery', onTap: onGallery),
            const SizedBox(width: 32),
            // Shutter button
            GestureDetector(
              onTap: onCapture,
              child: Container(
                width: 76, height: 76,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.25),
                      blurRadius: 0, spreadRadius: 5,
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 54, height: 54,
                    decoration: const BoxDecoration(
                        color: AppColors.primary, shape: BoxShape.circle),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 32),
            _CamBtn(icon: Icons.mic_rounded,
                label: 'Voice', onTap: onVoice),
          ],
        ),
        const SizedBox(height: 12),
        const Text('Hold steady for best results',
            style: TextStyle(color: Colors.white38, fontSize: 12)),
      ],
    );
  }
}

class _CamBtn extends StatelessWidget {
  final IconData icon;
  final String   label;
  final VoidCallback onTap;
  const _CamBtn({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Colors.white60)),
        ],
      ),
    );
  }
}

class _GlassBtn extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const _GlassBtn({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42, height: 42,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.4),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(child: child),
      ),
    );
  }
}