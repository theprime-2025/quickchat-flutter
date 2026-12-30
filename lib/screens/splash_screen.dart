import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import '../services/theme_controller.dart';

/// Cinematic JioHotstar/YouTube-style launch splash animation featuring:
/// - Deep midnight-indigo aurora stage with pulsing ambient glow
/// - Expanding cyan/indigo/pink shockwave ring
/// - Spring-pop gradient QuickChat logo with diagonal light-sweep shimmer
/// - Animated wordmark reveal with tightening letter spacing
/// - Glowing loading bar + soft harmonic launch chime FX
/// - Highlighted creator badge (`Anil Kumar L • @the_pri_me`)
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.nextScreen});

  final Widget nextScreen;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _pulseController;
  AudioPlayer? _audioPlayer;
  Timer? _navTimer;

  late final Animation<double> _ringScale;
  late final Animation<double> _ringOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _shimmerPos;
  late final Animation<double> _titleOpacity;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _progressWidth;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _ringScale = Tween<double>(begin: 0.25, end: 2.25).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.72, curve: Curves.easeOutCubic),
      ),
    );
    _ringOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.78), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.78, end: 0.0), weight: 70),
    ]).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
      ),
    );

    _logoScale = Tween<double>(begin: 0.28, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.05, 0.52, curve: Curves.easeOutBack),
      ),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.05, 0.30, curve: Curves.easeIn),
      ),
    );

    _shimmerPos = Tween<double>(begin: -1.4, end: 1.8).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.32, 0.78, curve: Curves.easeInOut),
      ),
    );

    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.38, 0.72, curve: Curves.easeOut),
      ),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.38),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.38, 0.75, curve: Curves.easeOutCubic),
      ),
    );

    _progressWidth = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.15, 0.96, curve: Curves.easeInOutCubic),
      ),
    );

    _introController.forward();
    _playLaunchChime();
    _navTimer = Timer(const Duration(milliseconds: 2450), _goNext);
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
        transitionDuration: const Duration(milliseconds: 480),
        pageBuilder: (_, _, _) => widget.nextScreen,
        transitionsBuilder: (_, animation, _, child) {
          final curve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.05, end: 1.0).animate(curve),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _introController.dispose();
    _pulseController.dispose();
    _audioPlayer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050714),
      body: GestureDetector(
        onTap: _goNext,
        child: AnimatedBuilder(
          animation: Listenable.merge([_introController, _pulseController]),
          builder: (context, _) {
            final pulse = _pulseController.value;
            return Stack(
              fit: StackFit.expand,
              children: [
                // Deep cinema radial aurora backdrop
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -0.15),
                      radius: 1.15,
                      colors: [
                        Color(0xFF1E1B4B),
                        Color(0xFF0B1026),
                        Color(0xFF04050E),
                      ],
                    ),
                  ),
                ),

                // Pulsing ambient halo behind emblem
                Center(
                  child: Container(
                    width: 310 + (pulse * 26),
                    height: 310 + (pulse * 26),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF6366F1).withValues(alpha: 0.36),
                          const Color(0xFFEC4899).withValues(alpha: 0.14),
                          const Color(0xFF06B6D4).withValues(alpha: 0.08),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),

                // Expanding JioHotstar-style shockwave glow ring
                Center(
                  child: Opacity(
                    opacity: _ringOpacity.value,
                    child: Transform.scale(
                      scale: _ringScale.value,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            width: 3.5,
                            color: const Color(0xFF38BDF8),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1)
                                  .withValues(alpha: 0.55),
                              blurRadius: 34,
                              spreadRadius: 6,
                            ),
                            BoxShadow(
                              color: const Color(0xFFEC4899)
                                  .withValues(alpha: 0.38),
                              blurRadius: 48,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Center Emblem + Wordmark + Progress Bar
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: _logoOpacity.value,
                        child: Transform.scale(
                          scale: _logoScale.value,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(32),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 112,
                                  height: 112,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(32),
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFF4F46E5),
                                        Color(0xFF9333EA),
                                        Color(0xFFEC4899),
                                      ],
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.45,
                                      ),
                                      width: 1.8,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF6366F1)
                                            .withValues(alpha: 0.55),
                                        blurRadius: 36,
                                        offset: const Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.chat_bubble_rounded,
                                    size: 56,
                                    color: Colors.white,
                                  ),
                                ),
                                // Diagonal light-sweep shimmer across logo
                                Positioned.fill(
                                  child: Transform.rotate(
                                    angle: -math.pi / 6,
                                    child: FractionalTranslation(
                                      translation: Offset(_shimmerPos.value, 0),
                                      child: Container(
                                        width: 46,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Colors.white.withValues(alpha: 0),
                                              Colors.white.withValues(
                                                alpha: 0.55,
                                              ),
                                              Colors.white.withValues(alpha: 0),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      SlideTransition(
                        position: _titleSlide,
                        child: Opacity(
                          opacity: _titleOpacity.value,
                          child: Column(
                            children: [
                              ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                      colors: [
                                        Colors.white,
                                        Color(0xFFA5F3FC),
                                        Color(0xFFF9A8D4),
                                      ],
                                    ).createShader(bounds),
                                child: Text(
                                  'QuickChat',
                                  style: TextStyle(
                                    fontSize: 40,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing:
                                        3.5 - (_titleOpacity.value * 2.5),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Real-Time Messaging • Smart AI • Cross-Platform',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  letterSpacing: 0.6,
                                  color: Colors.white.withValues(alpha: 0.74),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 34),
                      // Glowing YouTube/JioHotstar-style loading bar
                      Container(
                        width: 164,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: _progressWidth.value,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF06B6D4),
                                  Color(0xFF6366F1),
                                  Color(0xFFEC4899),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF38BDF8)
                                      .withValues(alpha: 0.75),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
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
                    opacity: _titleOpacity.value,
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
                            color: Colors.white.withValues(alpha: 0.18),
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
