import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme_design_system.dart';

/// The shared Royal Blue + Purple fantasy canvas used by every screen.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    this.showFloatingCoins = false,
  });

  final Widget child;
  final bool showFloatingCoins;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: auroraBackground),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: _FantasyBackgroundPainter(),
            ),
          ),
          if (showFloatingCoins)
            const IgnorePointer(
              child: _FloatingCoinsLayer(),
            ),
          child,
        ],
      ),
    );
  }
}

class _FantasyBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Ambient Royal Blue + Purple nebula light effects
    final topRightGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.85, -0.78),
        radius: 0.95,
        colors: [
          const Color(0xFF3B82F6).withValues(alpha: .36),
          const Color(0xFF6366F1).withValues(alpha: .14),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, topRightGlow);

    final midLeftGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.88, 0.12),
        radius: 0.85,
        colors: [
          const Color(0xFFA855F7).withValues(alpha: .32),
          const Color(0xFF7C3AED).withValues(alpha: .10),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, midLeftGlow);

    final bottomGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.25, 0.95),
        radius: 0.95,
        colors: [
          const Color(0xFFEC4899).withValues(alpha: .22),
          const Color(0xFF4F46E5).withValues(alpha: .14),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bottomGlow);

    // 2. Soft diagonal fantasy light beam
    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          const Color(0xFF60A5FA).withValues(alpha: .14),
          const Color(0xFFA78BFA).withValues(alpha: .06),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);

    final path = Path()
      ..moveTo(size.width * 0.42, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.54)
      ..lineTo(size.width * 0.15, size.height)
      ..lineTo(0, size.height)
      ..lineTo(0, size.height * 0.65)
      ..close();
    canvas.drawPath(path, beamPaint);

    // 3. Glowing stars & sparkles
    const stars = <(double, double, double, bool)>[
      (0.10, 0.08, 7.0, true),
      (0.28, 0.05, 3.0, false),
      (0.52, 0.11, 5.5, true),
      (0.84, 0.07, 8.0, true),
      (0.92, 0.19, 3.5, false),
      (0.16, 0.27, 4.0, false),
      (0.76, 0.31, 6.5, true),
      (0.07, 0.44, 6.0, true),
      (0.90, 0.49, 4.5, false),
      (0.32, 0.56, 3.0, false),
      (0.68, 0.64, 7.0, true),
      (0.14, 0.72, 4.5, false),
      (0.86, 0.77, 6.0, true),
      (0.46, 0.81, 3.5, false),
    ];
    for (final (fx, fy, r, fourPoint) in stars) {
      final center = Offset(size.width * fx, size.height * fy);
      final glowPaint = Paint()
        ..color =
            (fourPoint ? const Color(0xFFFFE58F) : const Color(0xFFC4B5FD))
                .withValues(alpha: .35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(center, r * 1.4, glowPaint);

      final corePaint = Paint()
        ..color = Colors.white.withValues(alpha: fourPoint ? .85 : .65);
      if (fourPoint) {
        final starPath = Path()
          ..moveTo(center.dx, center.dy - r)
          ..quadraticBezierTo(center.dx, center.dy, center.dx + r, center.dy)
          ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + r)
          ..quadraticBezierTo(center.dx, center.dy, center.dx - r, center.dy)
          ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - r)
          ..close();
        canvas.drawPath(starPath, corePaint);
      } else {
        canvas.drawCircle(center, r * 0.55, corePaint);
      }
    }

    // 4. Stylized clouds & gift boxes at the bottom
    _paintBottomCloudsAndGifts(canvas, size);
  }

  void _paintBottomCloudsAndGifts(Canvas canvas, Size size) {
    final baseY = size.height;

    // Back cloud layer
    final backCloudPaint = Paint()
      ..color = const Color(0xFF4338CA).withValues(alpha: .38);
    final backClouds = Path()
      ..moveTo(0, baseY)
      ..lineTo(0, baseY - 68)
      ..arcToPoint(Offset(size.width * 0.22, baseY - 82),
          radius: const Radius.circular(65), clockwise: true)
      ..arcToPoint(Offset(size.width * 0.48, baseY - 70),
          radius: const Radius.circular(72), clockwise: true)
      ..arcToPoint(Offset(size.width * 0.78, baseY - 86),
          radius: const Radius.circular(80), clockwise: true)
      ..arcToPoint(Offset(size.width, baseY - 62),
          radius: const Radius.circular(62), clockwise: true)
      ..lineTo(size.width, baseY)
      ..close();
    canvas.drawPath(backClouds, backCloudPaint);

    // Front soft cloud puffs
    final frontCloudPaint = Paint()
      ..color = const Color(0xFF6D28D9).withValues(alpha: .32);
    final frontClouds = Path()
      ..moveTo(0, baseY)
      ..lineTo(0, baseY - 40)
      ..arcToPoint(Offset(size.width * 0.30, baseY - 52),
          radius: const Radius.circular(56), clockwise: true)
      ..arcToPoint(Offset(size.width * 0.65, baseY - 44),
          radius: const Radius.circular(68), clockwise: true)
      ..arcToPoint(Offset(size.width, baseY - 48),
          radius: const Radius.circular(58), clockwise: true)
      ..lineTo(size.width, baseY)
      ..close();
    canvas.drawPath(frontClouds, frontCloudPaint);

    // Subtle glowing gift boxes nestled in the bottom clouds
    _drawGiftBox(
      canvas,
      Offset(size.width * 0.13, baseY - 76),
      26,
      const Color(0xFFEC4899),
      const Color(0xFFFDE047),
      -0.12,
    );
    _drawGiftBox(
      canvas,
      Offset(size.width * 0.85, baseY - 82),
      30,
      const Color(0xFF38BDF8),
      const Color(0xFFFDE047),
      0.10,
    );
  }

  void _drawGiftBox(
    Canvas canvas,
    Offset center,
    double boxSize,
    Color boxColor,
    Color ribbonColor,
    double tilt,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tilt);

    final glow = Paint()
      ..color = boxColor.withValues(alpha: .28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: boxSize, height: boxSize),
        const Radius.circular(6),
      ),
      glow,
    );

    final boxPaint = Paint()..color = boxColor.withValues(alpha: .55);
    final rect =
        Rect.fromCenter(center: Offset.zero, width: boxSize, height: boxSize);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)), boxPaint);

    final ribbonPaint = Paint()..color = ribbonColor.withValues(alpha: .72);
    canvas.drawRect(
      Rect.fromCenter(
          center: Offset.zero, width: boxSize * 0.2, height: boxSize),
      ribbonPaint,
    );
    canvas.drawRect(
      Rect.fromCenter(
          center: Offset.zero, width: boxSize, height: boxSize * 0.2),
      ribbonPaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FloatingCoinsLayer extends StatefulWidget {
  const _FloatingCoinsLayer();

  @override
  State<_FloatingCoinsLayer> createState() => _FloatingCoinsLayerState();
}

class _FloatingCoinsLayerState extends State<_FloatingCoinsLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const coins = <(double, double, double, double)>[
      (0.06, 0.14, 24, 0.0),
      (0.89, 0.12, 28, 1.1),
      (0.92, 0.36, 22, 2.2),
      (0.04, 0.48, 26, 3.0),
      (0.88, 0.63, 24, 0.8),
      (0.07, 0.78, 28, 1.9),
      (0.84, 0.84, 22, 2.7),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value * 2 * math.pi;
            return Stack(
              children: [
                for (final (fx, fy, size, phase) in coins)
                  Positioned(
                    left: constraints.maxWidth * fx + math.sin(t + phase) * 5,
                    top: constraints.maxHeight * fy + math.cos(t + phase) * 7,
                    child: Transform.rotate(
                      angle: math.sin(t + phase) * 0.18,
                      child: Opacity(
                        opacity: 0.55,
                        child: _GoldCoinBadge(size: size),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _GoldCoinBadge extends StatelessWidget {
  const _GoldCoinBadge({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF099),
            Color(0xFFFFC837),
            Color(0xFFE08E0B),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFFFF7CC).withValues(alpha: .75),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFC837).withValues(alpha: .42),
            blurRadius: 12,
          ),
        ],
      ),
      child: Center(
        child: Icon(
          Icons.star_rounded,
          size: size * 0.56,
          color: const Color(0xFF92400E),
        ),
      ),
    );
  }
}

/// Scaffold on a Royal Blue + Purple fantasy canvas with consistent system UI styling.
class PremiumScaffold extends StatelessWidget {
  const PremiumScaffold({
    super.key,
    required this.body,
    this.bottomNavigationBar,
    this.appBar,
    this.floatingActionButton,
    this.resizeToAvoidBottomInset = true,
    this.drawer,
    this.showFloatingCoins = false,
  });

  final Widget body;
  final Widget? bottomNavigationBar;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final bool resizeToAvoidBottomInset;
  final Widget? drawer;
  final bool showFloatingCoins;

  @override
  Widget build(BuildContext context) {
    return AuroraBackground(
      showFloatingCoins: showFloatingCoins,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        drawer: drawer,
        appBar: appBar,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: bottomNavigationBar,
        body: body,
      ),
    );
  }
}

/// Transparent app-bar with a soft glass blur and a premium back button.
class PremiumAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PremiumAppBar({
    super.key,
    this.title,
    this.subtitle,
    this.actions,
    this.showBack = true,
    this.onBack,
  });

  final String? title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showBack;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(66);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      leadingWidth: showBack ? 64 : 20,
      leading: showBack
          ? Padding(
              padding: const EdgeInsets.only(left: 14),
              child: _GlassCircleButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: onBack ?? () => Navigator.of(context).maybePop(),
              ),
            )
          : null,
      titleSpacing: showBack ? 4 : 20,
      title: title == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title!,
                  style: heading3.copyWith(fontSize: 18),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: bodySmall.copyWith(fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
      actions: [
        ...?actions,
        const SizedBox(width: 8),
      ],
    );
  }
}

class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(100),
          onTap: onTap,
          child: Ink(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: surfaceAlt,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x267C3AED)),
            ),
            child: Icon(icon, size: 18, color: brandPurple),
          ),
        ),
      ),
    );
  }
}

/// Small helper for consistent horizontal page padding.
const EdgeInsets pagePadding = EdgeInsets.symmetric(horizontal: 20);

/// A rounded, gradient-filled highlight strip used for hero headers.
class PremiumHeroBanner extends StatelessWidget {
  const PremiumHeroBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.auto_awesome_rounded,
    this.trailing,
    this.gradient = brandGradient,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? trailing;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(radiusXL),
        boxShadow: glowPurple(blur: 30, alpha: .35),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -26,
            child: Icon(
              icon,
              size: 128,
              color: Colors.white.withValues(alpha: .12),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style:
                          heading2.copyWith(color: Colors.white, fontSize: 19),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: bodyMedium.copyWith(
                        color: Colors.white.withValues(alpha: .82),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 12),
                trailing!,
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Simple animated fade+slide entry used for lists and cards.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = 18,
    this.duration = const Duration(milliseconds: 460),
  });

  final Widget child;
  final Duration delay;
  final double offset;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration + delay,
      curve: premiumCurve,
      builder: (context, value, child) {
        final t = delay == Duration.zero
            ? value
            : ((value * duration.inMilliseconds + delay.inMilliseconds) /
                    (duration + delay).inMilliseconds)
                .clamp(0.0, 1.0);
        final eased = Curves.easeOutCubic.transform(t);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset(0, offset * (1 - eased)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// A soft floating "pill" label, e.g. "LIVE" or "HOT".
class GlowPill extends StatelessWidget {
  const GlowPill({
    super.key,
    required this.label,
    this.icon,
    this.gradient = brandGradient,
    this.foreground = Colors.white,
  });

  final String label;
  final IconData? icon;
  final Gradient gradient;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(100),
        boxShadow: [
          BoxShadow(
            color: (gradient.colors.first).withValues(alpha: .14),
            blurRadius: 14,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: bodySmall.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
              letterSpacing: .3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Utility: paints a soft radial glow behind a widget (used for coin icons).
class AmbientGlow extends StatelessWidget {
  const AmbientGlow({
    super.key,
    required this.child,
    this.color = brandViolet,
    this.size = 120,
  });

  final Widget child;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  color.withValues(alpha: .45),
                  color.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Decorative progress arc used by loading states.
class OrbitPainter extends CustomPainter {
  OrbitPainter({
    required this.progress,
    required this.color,
    this.strokeWidth = 3,
    this.startAngle = -math.pi / 2,
    this.sweep = math.pi * 1.35,
  });

  final double progress;
  final Color color;
  final double strokeWidth;
  final double startAngle;
  final double sweep;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth
      ..shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + math.pi * 2,
        colors: [
          color.withValues(alpha: 0),
          color,
          brandPink,
        ],
      ).createShader(rect);
    canvas.drawArc(
      rect.deflate(strokeWidth / 2),
      startAngle + progress * math.pi * 2,
      sweep,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant OrbitPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
