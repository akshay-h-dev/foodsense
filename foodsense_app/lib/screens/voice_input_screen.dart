import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import '../navigation.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

const _exampleChips = [
  'bowl of rice', '2 eggs', 'cup of chai', 'roti', 'dal makhani',
];

/// Voice input screen:
///  1. User taps the mic — [SpeechToText] starts listening.
///  2. Recognised text is shown live in the transcript box.
///  3. User taps mic again (or speech ends automatically) — listening stops.
///  4. User taps "Analyse Meal" — text is sent to POST /voice.
///  5. On success, navigates to [NutritionResultScreen].
///  6. [FlutterTts] is pre-initialised here and passed to the result screen
///     so it can read out the nutrition summary.
class VoiceInputScreen extends StatefulWidget {
  const VoiceInputScreen({super.key});

  @override
  State<VoiceInputScreen> createState() => _VoiceInputScreenState();
}

class _VoiceInputScreenState extends State<VoiceInputScreen>
    with SingleTickerProviderStateMixin {
  // ── STT ────────────────────────────────────────────────────────────────────
  final _stt = stt.SpeechToText();
  bool _sttAvailable = false;
  bool _listening    = false;

  // ── TTS ────────────────────────────────────────────────────────────────────
  final _tts = FlutterTts();

  // ── UI state ───────────────────────────────────────────────────────────────
  String  _transcript = '';
  bool    _done       = false;
  bool    _loading    = false;
  String? _error;

  // Pulse animation for mic rings
  late AnimationController _pulseCtrl;

  // ─────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();

    _initStt();
    _initTts();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _stt.stop();
    _tts.stop();
    super.dispose();
  }

  // ── Initialisation ─────────────────────────────────────────────────────────

  Future<void> _initStt() async {
    _sttAvailable = await _stt.initialize(
      onStatus: (status) {
        // 'done' or 'notListening' fires when the device auto-stops
        if (status == 'done' || status == 'notListening') {
          if (mounted && _listening) {
            setState(() {
              _listening = false;
              _done      = _transcript.isNotEmpty;
            });
          }
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() {
            _listening = false;
            _error     = 'Speech recognition error: ${error.errorMsg}';
          });
        }
      },
    );
    if (mounted) setState(() {}); // rebuild to reflect availability
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('en-IN'); // Indian English accent
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  // ── Mic button handler ─────────────────────────────────────────────────────

  Future<void> _handleMicPress() async {
    setState(() { _error = null; });

    if (_listening) {
      // ── Stop listening ────────────────────────────────────────────────────
      await _stt.stop();
      setState(() {
        _listening = false;
        _done      = _transcript.isNotEmpty;
      });
      return;
    }

    if (!_sttAvailable) {
      setState(() => _error = 'Microphone permission denied or unavailable.');
      return;
    }

    // ── Start listening ───────────────────────────────────────────────────────
    setState(() {
      _listening   = true;
      _done        = false;
      _transcript  = '';
    });

    await _stt.listen(
      onResult: (result) {
        setState(() {
          _transcript = result.recognizedWords;
          // If confidence is high and finalResult, mark done automatically
          if (result.finalResult) {
            _listening = false;
            _done      = _transcript.isNotEmpty;
          }
        });
      },
      listenFor:     const Duration(seconds: 30),
      pauseFor:      const Duration(seconds: 3),
      partialResults: true,
      localeId:      'en_IN', // Indian English
    );
  }

  // ── Use an example chip ────────────────────────────────────────────────────

  void _handleChip(String chip) {
    _stt.stop();
    setState(() {
      _transcript = chip;
      _listening  = false;
      _done       = true;
    });
  }

  // ── Submit to API ──────────────────────────────────────────────────────────

  Future<void> _analyse() async {
    if (_transcript.isEmpty) return;
    setState(() { _loading = true; _error = null; });

    try {
      final result = await ApiService.instance.predictFromText(_transcript);
      if (!mounted) return;
      setState(() => _loading = false);
      // Pass the TTS instance along so result screen can call readout
      goToResult(result);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = e.message; });
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Back button
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: goBack,
                  child: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 8)
                      ],
                    ),
                    child: const Icon(Icons.arrow_back_rounded,
                        color: AppColors.textDark, size: 20),
                  ),
                ),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 8),

                    // Header
                    const Text('Describe your meal',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark)),
                    const SizedBox(height: 8),
                    const Text(
                        'Say what you ate and how much — '
                            'our AI will calculate the nutrition',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textMid,
                            height: 1.6)),
                    const SizedBox(height: 32),

                    // ── Mic button with pulsing rings ─────────────────────────
                    SizedBox(
                      width: 180, height: 180,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Pulsing rings (only while listening)
                          if (_listening)
                            for (int i = 1; i <= 3; i++)
                              AnimatedBuilder(
                                animation: _pulseCtrl,
                                builder: (_, __) {
                                  final v = ((_pulseCtrl.value +
                                      (i - 1) * 0.33) %
                                      1.0);
                                  final sz = 96.0 + i * 36.0 * v;
                                  return Opacity(
                                    opacity: (1 - v) * 0.5,
                                    child: Container(
                                      width: sz, height: sz,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppColors.primary
                                              .withOpacity(0.25),
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),

                          // Mic button
                          GestureDetector(
                            onTap: _handleMicPress,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 96, height: 96,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: _listening
                                      ? [const Color(0xFFFF7043),
                                    const Color(0xFFe85d30)]
                                      : _done
                                      ? [AppColors.primaryLight,
                                    AppColors.primaryLight]
                                      : [AppColors.primary,
                                    AppColors.primaryDark],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (_listening
                                        ? AppColors.orange
                                        : AppColors.primary)
                                        .withOpacity(0.45),
                                    blurRadius: 32,
                                  ),
                                ],
                              ),
                              child: Icon(Icons.mic_rounded,
                                  size: 36,
                                  color: (_done && !_listening)
                                      ? AppColors.primary
                                      : Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Status label
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 300),
                      style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600,
                        color: _listening
                            ? AppColors.orange
                            : AppColors.textMid,
                      ),
                      child: Text(_listening
                          ? 'Listening...'
                          : _done
                          ? 'Done — tap Analyse to continue'
                          : 'Tap to speak'),
                    ),

                    const SizedBox(height: 24),

                    // ── Transcript box ────────────────────────────────────────
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 96),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: (_listening || _done)
                              ? AppColors.primary
                              : AppColors.border,
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 12)
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('RECOGNISED TEXT',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textLight)),
                          const SizedBox(height: 8),
                          _transcript.isEmpty
                              ? const Text(
                              'Your spoken text will appear here...',
                              style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFFD1D5DB)))
                              : Text(
                              '"$_transcript"',
                              style: const TextStyle(
                                  fontSize: 15,
                                  color: AppColors.textDark,
                                  height: 1.6,
                                  fontStyle: FontStyle.italic)),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ── Error banner ──────────────────────────────────────────
                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: const Color(0xFFFECACA), width: 1.5),
                        ),
                        child: Text(_error!,
                            style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFFDC2626))),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // ── Analyse button (shown when done) ──────────────────────
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _done
                          ? SizedBox(
                        width: double.infinity, height: 52,
                        child: _loading
                            ? Container(
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius:
                            BorderRadius.circular(16),
                          ),
                          child: const Center(
                            child: SizedBox(
                              width: 22, height: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            ),
                          ),
                        )
                            : ElevatedButton.icon(
                          onPressed: _analyse,
                          icon: const Icon(
                              Icons.volume_up_rounded,
                              size: 20),
                          label: const Text('Analyse Meal',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                        ),
                      )
                          : const SizedBox.shrink(),
                    ),

                    const SizedBox(height: 24),

                    // ── Example chips ─────────────────────────────────────────
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Try saying...',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textLight)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8, runSpacing: 8,
                            children: _exampleChips.map((chip) =>
                                GestureDetector(
                                  onTap: () => _handleChip(chip),
                                  child: Container(
                                    height: 34,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius:
                                      BorderRadius.circular(100),
                                      border: Border.all(
                                          color: AppColors.border,
                                          width: 1.5),
                                    ),
                                    child: Center(
                                      child: Text(chip,
                                          style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textMid)),
                                    ),
                                  ),
                                )).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}