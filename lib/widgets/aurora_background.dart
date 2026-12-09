import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme_design_system.dart';

/// The shared soft lavender-white canvas used by every screen.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: auroraBackground),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: _SoftDiagonalRayPainter(),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _SoftDiagonalRayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final topRightGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.85, -0.75),
        radius: 0.95,
        colors: [
          const Color(0xFFDCD6FF).withValues(alpha: .55),
          const Color(0xFFDCD6FF).withValues(alpha: 0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, topRightGlow);

    final midLeftGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.9, 0.25),
        radius: 0.85,
        colors: [
          const Color(0xFFE3ECFF).withValues(alpha: .52),
          const Color(0xFFE3ECFF).withValues(alpha: 0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, midLeftGlow);

    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          const Color(0xFFDFD8FF).withValues(alpha: .28),
          const Color(0xFFE8EEFF).withValues(alpha: .06),
          const Color(0xFFFFFFFF).withValues(alpha: 0),
        ],
      ).createShader(Offset.zero & size);

    final path = Path()
      ..moveTo(size.width * 0.45, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.55)
      ..lineTo(size.width * 0.15, size.height)
      ..lineTo(0, size.height)
      ..lineTo(0, size.height * 0.65)
      ..close();
    canvas.drawPath(path, beamPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Scaffold on a lavender-white canvas with consistent system UI styling.
class PremiumScaffold extends StatelessWidget {
  const PremiumScaffold({
    super.key,
    required this.body,
    this.bottomNavigationBar,
    this.appBar,
    this.floatingActionButton,
    this.resizeToAvoidBottomInset = true,
    this.drawer,
  });

  final Widget body;
  final Widget? bottomNavigationBar;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final bool resizeToAvoidBottomInset;
  final Widget? drawer;

  @override
  Widget build(BuildContext context) {
    return AuroraBackground(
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
