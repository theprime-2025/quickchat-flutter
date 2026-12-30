import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import '../services/theme_controller.dart';

/// Fresh cinematic launch animation: **Aurora Ribbons & 3D Emblem Flip**.
/// Features twin sweeping aurora silk ribbons, a smooth 3D Y-axis perspective
/// flip revealing the QuickChat emblem, staggered letter-by-letter wordmark
/// rise, soft Cmaj9 launch chime FX, and creator highlight (`Anil Kumar L`).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.nextScreen});

  final Widget nextScreen;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const String _wordmark = 'QuickChat';

  late final AnimationController _controller;
  AudioPlayer? _audioPlayer;
  Timer? _navTimer;

  late final Animation<double> _ribbonSlide;
  late final Animation<double> _flipAngle;
  late final Animation<double> _emblemOpacity;
  late final Animation<double> _metaOpacity;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );

    _ribbonSlide = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.85, curve: Curves.easeOutCubic),
    );
    _flipAngle = Tween<double>(begin: -math.pi * 0.65, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.05, 0.56, curve: Curves.easeOutCubic),
      ),
    );
    _emblemOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.02, 0.30, curve: Curves.easeIn),
    );
    _metaOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.58, 0.90, curve: Curves.easeOut),
    );

    _controller.forward();
    _playLaunchChime();
    _navTimer = Timer(const Duration(milliseconds: 2350), _goNext);
  }

  Future<void> _playLaunchChime() async {
    if (!ThemeController.soundEnabled.value) return;
    try {
      _audioPlayer = AudioPlayer();
      await _audioPlayer!.setVolume(0.48);
      await _audioPlayer!.play(AssetSource('sounds/launch_chime.wav'));
    } catch (_) {
      // Silently ignore audio playback errors on muted/headless platforms.
    }
  }

  void _goNext() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => widget.nextScreen,
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    _audioPlayer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      backgroundColor: const Color(0xFF060512),
      body: GestureDetector(
        onTap: _goNext,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final ribbonT = _ribbonSlide.value;
            return Stack(
              fit: StackFit.expand,
              children: [
                // Deep obsidian-violet stage
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF05040E),
                        Color(0xFF100E2B),
                        Color(0xFF07091A),
                      ],
                    ),
                  ),
                ),

                // Sweeping Aurora Ribbon 1 (Cyan -> Indigo)
                Positioned(
                  top: size.height * 0.14,
                  left: -size.width * 0.9 + (size.width * 0.72 * ribbonT),
                  child: Transform.rotate(
                    angle: -0.18,
                    child: Opacity(
                      opacity: (1.0 - (ribbonT * 0.35)).clamp(0.0, 1.0),
                      child: Container(
                        width: size.width * 1.15,
                        height: 68,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              const Color(0xFF06B6D4).withValues(alpha: 0.38),
                              const Color(0xFF6366F1).withValues(alpha: 0.34),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Sweeping Aurora Ribbon 2 (Violet -> Rose)
                Positioned(
                  bottom: size.height * 0.16,
                  right: -size.width * 0.9 + (size.width * 0.72 * ribbonT),
                  child: Transform.rotate(
                    angle: -0.18,
                    child: Opacity(
                      opacity: (1.0 - (ribbonT * 0.35)).clamp(0.0, 1.0),
                      child: Container(
                        width: size.width * 1.15,
                        height: 58,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              const Color(0xFFEC4899).withValues(alpha: 0.30),
                              const Color(0xFF8B5CF6).withValues(alpha: 0.34),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Center 3D Flipping Emblem + Staggered Letter Reveal
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: _emblemOpacity.value,
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0018)
                            ..rotateY(_flipAngle.value),
                          child: Container(
                            width: 102,
                            height: 102,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF06B6D4),
                                  Color(0xFF4F46E5),
                                  Color(0xFFEC4899),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.48),
                                width: 1.6,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF06B6D4)
                                      .withValues(alpha: 0.34),
                                  blurRadius: 32,
                                  offset: const Offset(-6, 8),
                                ),
                                BoxShadow(
                                  color: const Color(0xFFEC4899)
                                      .withValues(alpha: 0.30),
                                  blurRadius: 32,
                                  offset: const Offset(6, 10),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.chat_bubble_rounded,
                              size: 50,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Letter-by-letter staggered rise for "QuickChat"
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(_wordmark.length, (i) {
                          final start = 0.28 + (i * 0.04);
                          final end = (start + 0.22).clamp(0.0, 1.0);
                          final t = Interval(
                            start,
                            end,
                            curve: Curves.easeOutCubic,
                          ).transform(_controller.value);
                          return Opacity(
                            opacity: t,
                            child: Transform.translate(
                              offset: Offset(0, (1.0 - t) * 18),
                              child: Text(
                                _wordmark[i],
                                style: TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                  color: i >= 5
                                      ? const Color(0xFF67E8F9)
                                      : Colors.white,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 8),
                      Opacity(
                        opacity: _metaOpacity.value,
                        child: Text(
                          'Real-Time Messaging • Smart AI • Live GPS',
                          style: TextStyle(
                            fontSize: 12.5,
                            letterSpacing: 0.5,
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Highlighted Creator Credit Pill
                Positioned(
                  bottom: 32,
                  left: 20,
                  right: 20,
                  child: Opacity(
                    opacity: _metaOpacity.value,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: Colors.white.withValues(alpha: 0.08),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.20),
                          ),
                        ),
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                            children: [
                              TextSpan(text: 'Created by '),
                              TextSpan(
                                text: 'Anil Kumar L',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFA5F3FC),
                                ),
                              ),
                              TextSpan(text: '  •  '),
                              TextSpan(
                                text: '@the_pri_me',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFF9A8D4),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
