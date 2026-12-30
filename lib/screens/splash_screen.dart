import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import '../services/theme_controller.dart';

/// Calm, minimalist launch splash screen (cinema aperture fade + soft chime
/// sound FX) — replaces busy ring/shimmer motion with a clean 1.5s intro.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.nextScreen});

  final Widget nextScreen;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _lineFactor;

  AudioPlayer? _audioPlayer;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );

    _opacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
      ),
    );
    _lineFactor = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.28, 0.95, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
    _playLaunchChime();
    _navTimer = Timer(const Duration(milliseconds: 1550), _goNext);
  }

  Future<void> _playLaunchChime() async {
    if (!ThemeController.soundEnabled.value) return;
    try {
      _audioPlayer = AudioPlayer();
      await _audioPlayer!.setVolume(0.45);
      await _audioPlayer!.play(AssetSource('sounds/launch_chime.wav'));
    } catch (_) {
      // Silently ignore audio errors on headless/muted platforms.
    }
  }

  void _goNext() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF04050A) : const Color(0xFFF8FAFF);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark
        ? Colors.white.withValues(alpha: 0.60)
        : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: bgColor,
      body: GestureDetector(
        onTap: _goNext,
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Opacity(
                opacity: _opacity.value,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.scale(
                      scale: _logoScale.value,
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4F46E5)
                                  .withValues(alpha: isDark ? 0.35 : 0.22),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.chat_bubble_rounded,
                          size: 38,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'QuickChat',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Minimal cinema aperture horizontal line reveal
                    Container(
                      width: 112,
                      height: 2.5,
                      alignment: Alignment.center,
                      child: FractionallySizedBox(
                        widthFactor: _lineFactor.value,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : const Color(0xFF4F46E5).withValues(alpha: 0.08),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.16)
                              : const Color(0xFF4F46E5).withValues(alpha: 0.20),
                        ),
                      ),
                      child: RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: TextStyle(fontSize: 11.5, color: subColor),
                          children: [
                            const TextSpan(text: 'Created by '),
                            TextSpan(
                              text: 'Anil Kumar L',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? const Color(0xFFA5B4FC)
                                    : const Color(0xFF3730A3),
                              ),
                            ),
                            const TextSpan(text: '  •  '),
                            TextSpan(
                              text: '@the_pri_me',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFFF472B6)
                                    : const Color(0xFFDB2777),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
