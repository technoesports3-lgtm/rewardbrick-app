import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme_design_system.dart';

/// The premium canvas every screen sits on: a deep aurora gradient with three
/// slowly drifting ambient light orbs. No screen in Reward Brick may render a
/// plain white background — wrap it with [PremiumScaffold] instead.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    this.animate = true,
  });

  final Widget child;
  final bool animate;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    } else {
      _controller.value = .35;
    }
  }

  @override
  void didUpdateWidget(covariant AuroraBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: auroraBackground),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(_controller.value);
              return Stack(
                fit: StackFit.expand,
                children: [
                  _orb(
                    alignment: Alignment(-1.15 + .35 * t, -1.05 + .25 * t),
                    color: brandViolet.withValues(alpha: .34),
                    size: .95,
                  ),
                  _orb(
                    alignment: Alignment(1.2 - .4 * t, -.35 + .45 * t),
                    color: brandMagenta.withValues(alpha: .24),
                    size: .8,
                  ),
                  _orb(
                    alignment: Alignment(-.4 + .5 * t, 1.25 - .25 * t),
                    color: brandPurple.withValues(alpha: .26),
                    size: 1.05,
                  ),
                ],
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }

  Widget _orb({
    required Alignment alignment,
    required Color color,
    required double size,
  }) {
    return Align(
      alignment: alignment,
      child: FractionallySizedBox(
        widthFactor: size,
        heightFactor: size,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [color, color.withValues(alpha: 0)],
                stops: const [0, 1],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Scaffold + aurora canvas + correct system UI styling.
class PremiumScaffold extends StatelessWidget {
  const PremiumScaffold({
    super.key,
    required this.body,
    this.bottomNavigationBar,
    this.appBar,
    this.floatingActionButton,
    this.resizeToAvoidBottomInset = true,
    this.drawer,
    this.animateBackground = true,
  });

  final Widget body;
  final Widget? bottomNavigationBar;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final bool resizeToAvoidBottomInset;
  final Widget? drawer;
  final bool animateBackground;

  @override
  Widget build(BuildContext context) {
    return AuroraBackground(
      animate: animateBackground,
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
              color: const Color(0x1AFFFFFF),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x26FFFFFF)),
            ),
            child: Icon(icon, size: 18, color: textPrimary),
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
                      style: heading2.copyWith(color: Colors.white, fontSize: 19),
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
            color: (gradient.colors.first).withValues(alpha: .35),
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
