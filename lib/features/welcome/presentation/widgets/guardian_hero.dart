import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/sparkle_field.dart';

/// The Obsidian Guardian, alive: floating, glowing, and happy to be poked.
class GuardianHero extends StatefulWidget {
  const GuardianHero({super.key});

  static const asset = 'assets/images/guardian_mascot.png';

  /// Width / height of the mascot artwork.
  static const _aspect = 1000 / 952;

  @override
  State<GuardianHero> createState() => _GuardianHeroState();
}

class _GuardianHeroState extends State<GuardianHero>
    with TickerProviderStateMixin {
  late final _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  late final _rays = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 48),
  );
  late final _poke = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );

  static const _greeting = "Hi! I'm your Guardian.";
  static const _quips = [
    'Paws off my vault!',
    'Nothing gets past me.',
    'Your secrets are safe.',
    'Purr-fectly protected.',
  ];

  String? _bubble;
  int _quipIndex = 0;
  Timer? _bubbleTimer;

  // Squash-and-stretch hop, keyed to the poke animation.
  static final _scaleY = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 0.88), weight: 15),
    TweenSequenceItem(tween: Tween(begin: 0.88, end: 1.08), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 1.08, end: 0.97), weight: 25),
    TweenSequenceItem(tween: Tween(begin: 0.97, end: 1), weight: 30),
  ]);
  static final _scaleX = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.1), weight: 15),
    TweenSequenceItem(tween: Tween(begin: 1.1, end: 0.95), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.02), weight: 25),
    TweenSequenceItem(tween: Tween(begin: 1.02, end: 1), weight: 30),
  ]);
  static final _hop = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(0), weight: 15),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0,
        end: 30,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 30,
        end: 0,
      ).chain(CurveTween(curve: Curves.bounceOut)),
      weight: 55,
    ),
  ]);

  @override
  void initState() {
    super.initState();
    // Say hello once the entrance animation has settled.
    _bubbleTimer = Timer(
      const Duration(milliseconds: 1500),
      () => _say(_greeting),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _idle.stop();
      _rays.stop();
    } else {
      if (!_idle.isAnimating) _idle.repeat();
      if (!_rays.isAnimating) _rays.repeat();
    }
  }

  @override
  void dispose() {
    _bubbleTimer?.cancel();
    _idle.dispose();
    _rays.dispose();
    _poke.dispose();
    super.dispose();
  }

  void _say(String text) {
    if (!mounted) return;
    setState(() => _bubble = text);
    _bubbleTimer?.cancel();
    _bubbleTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _bubble = null);
    });
  }

  void _onPoke() {
    HapticFeedback.mediumImpact();
    _poke.forward(from: 0);
    _say(_quips[_quipIndex]);
    _quipIndex = (_quipIndex + 1) % _quips.length;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(
          constraints.maxWidth * 0.88,
          constraints.maxHeight * 0.86 * GuardianHero._aspect,
        );
        final height = width / GuardianHero._aspect;
        final mascotTop = (constraints.maxHeight - height) / 2;

        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // Slowly turning god-rays behind everything.
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _RaysPainter(_rays, width)),
              ),
            ),
            // Breathing aura.
            AnimatedBuilder(
              animation: _idle,
              builder: (context, _) {
                final pulse = (math.sin(_idle.value * 2 * math.pi) + 1) / 2;
                return IgnorePointer(
                  child: Container(
                    width: width * 1.1,
                    height: width * 1.1,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.accent.withValues(
                            alpha: 0.3 + 0.15 * pulse,
                          ),
                          AppColors.accentDeep.withValues(alpha: 0.08),
                          AppColors.accentDeep.withValues(alpha: 0),
                        ],
                        stops: const [0, 0.55, 1],
                      ),
                    ),
                  ),
                );
              },
            ),
            const Positioned.fill(child: SparkleField(count: 22, seed: 11)),
            // Pool of light + shadow on the "floor", shrinking as it rises.
            Positioned(
              top: mascotTop + height * 0.9,
              child: AnimatedBuilder(
                animation: Listenable.merge([_idle, _poke]),
                builder: (context, _) {
                  final lift =
                      (math.sin(_idle.value * 2 * math.pi) + 1) / 2 +
                      _hop.transform(_poke.value) / 30;
                  final scale = 1 - 0.12 * lift.clamp(0, 1.5);
                  return Transform.scale(
                    scaleX: scale,
                    child: Container(
                      width: width * 0.6,
                      height: 26,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.45),
                            blurRadius: 30,
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.6),
                            blurRadius: 14,
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            // The Guardian.
            AnimatedBuilder(
              animation: Listenable.merge([_idle, _poke]),
              builder: (context, child) {
                final bob = math.sin(_idle.value * 2 * math.pi) * 7;
                final t = _poke.value;
                return Transform.translate(
                  offset: Offset(0, -bob - _hop.transform(t)),
                  child: Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.diagonal3Values(
                      _scaleX.transform(t),
                      _scaleY.transform(t),
                      1,
                    ),
                    child: child,
                  ),
                );
              },
              child: Semantics(
                image: true,
                label: 'Obsidian Guardian mascot. Tap to say hi.',
                child: GestureDetector(
                  onTap: _onPoke,
                  child: Image.asset(
                    GuardianHero.asset,
                    width: width,
                    height: height,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
            // Sparkle burst on poke.
            IgnorePointer(
              child: CustomPaint(
                size: Size(width, height),
                painter: _BurstPainter(_poke),
              ),
            ),
            // Speech bubble.
            Positioned(
              top: math.max(0, mascotTop - 8),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: animation,
                    alignment: Alignment.bottomCenter,
                    child: child,
                  ),
                ),
                child: _bubble == null
                    ? const SizedBox.shrink(key: ValueKey('none'))
                    : _SpeechBubble(key: ValueKey(_bubble), text: _bubble!),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.35),
            blurRadius: 24,
          ),
        ],
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Soft rotating rays of violet light, fading out towards the edges.
class _RaysPainter extends CustomPainter {
  _RaysPainter(this.animation, this.heroWidth) : super(repaint: animation);

  final Animation<double> animation;
  final double heroWidth;

  static const _rayCount = 12;

  static final (List<Color>, List<double>) _sweep = () {
    final colors = <Color>[];
    final stops = <double>[];
    for (var i = 0; i < _rayCount; i++) {
      colors
        ..add(AppColors.accent.withValues(alpha: 0))
        ..add(AppColors.accent.withValues(alpha: 0.13));
      stops
        ..add(i / _rayCount)
        ..add((i + 0.5) / _rayCount);
    }
    colors.add(AppColors.accent.withValues(alpha: 0));
    stops.add(1);
    return (colors, stops);
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final radius = heroWidth * 0.85;
    final rect = Rect.fromCircle(center: Offset.zero, radius: radius);

    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(animation.value * 2 * math.pi)
      ..saveLayer(rect, Paint());
    canvas
      ..drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..shader = SweepGradient(
            colors: _sweep.$1,
            stops: _sweep.$2,
          ).createShader(rect),
      )
      ..drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = const RadialGradient(
            colors: [Colors.white, Colors.white, Colors.transparent],
            stops: [0, 0.3, 1],
          ).createShader(rect),
      )
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_RaysPainter oldDelegate) =>
      oldDelegate.heroWidth != heroWidth;
}

/// Sparkles flung outward from the Guardian when poked.
class _BurstPainter extends CustomPainter {
  _BurstPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  static const _colors = [
    AppColors.accentBright,
    AppColors.memories,
    AppColors.links,
  ];

  static final _particles = List.generate(16, (i) {
    final random = math.Random(i * 31 + 3);
    return (
      angle: i / 16 * 2 * math.pi + random.nextDouble() * 0.4,
      distance: 0.55 + random.nextDouble() * 0.4,
      size: 3.0 + random.nextDouble() * 4,
      color: _colors[i % _colors.length],
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t == 0 || t == 1) return;

    final travel = Curves.easeOutCubic.transform(t);
    final fade = 1 - Curves.easeIn.transform(t);
    final center = Offset(size.width / 2, size.height * 0.55);
    final reach = size.width * 0.55;

    for (final p in _particles) {
      final position =
          center +
          Offset(math.cos(p.angle), math.sin(p.angle)) *
              reach *
              p.distance *
              travel;
      canvas.drawPath(
        sparklePath(position, p.size * (1 - 0.4 * t)),
        Paint()..color = p.color.withValues(alpha: fade),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) => false;
}
