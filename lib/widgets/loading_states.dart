import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme_design_system.dart';
import 'aurora_background.dart';

/// Small inline spinner with the brand's signature orbiting arc.
class ConnectingLoader extends StatefulWidget {
  const ConnectingLoader({
    super.key,
    this.size = 54,
    this.color = brandViolet,
    this.strokeWidth = 3,
    this.icon = Icons.cloud_sync_rounded,
  });

  final double size;
  final Color color;
  final double strokeWidth;
  final IconData? icon;

  @override
  State<ConnectingLoader> createState() => _ConnectingLoaderState();
}

class _ConnectingLoaderState extends State<ConnectingLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(widget.size),
              painter: OrbitPainter(
                progress: _controller.value,
                color: widget.color,
                strokeWidth: widget.strokeWidth,
              ),
            ),
            if (widget.icon != null)
              Icon(
                widget.icon,
                size: widget.size * .34,
                color: widget.color.withValues(alpha: .9),
              ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen "Connecting with server…" experience used for network loads.
class PremiumLoadingView extends StatefulWidget {
  const PremiumLoadingView({
    super.key,
    this.message = 'Connecting with server',
    this.subtitle,
    this.showAurora = true,
  });

  final String message;
  final String? subtitle;
  final bool showAurora;

  @override
  State<PremiumLoadingView> createState() => _PremiumLoadingViewState();
}

class _PremiumLoadingViewState extends State<PremiumLoadingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 168,
              height: 168,
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) => Stack(
                  alignment: Alignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      _pulseRing(
                        progress: (_pulse.value + i / 3) % 1,
                      ),
                    AmbientGlow(
                      size: 108,
                      child: Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: brandGradient,
                          boxShadow: glowPurple(blur: 34, alpha: .5),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            _AnimatedEllipsisText(text: widget.message),
            const SizedBox(height: 10),
            Text(
              widget.subtitle ?? 'Fetching your latest rewards securely',
              textAlign: TextAlign.center,
              style: bodySmall.copyWith(
                color: textTertiary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: 150,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  minHeight: 4,
                  backgroundColor: surfaceHigh,
                  valueColor: const AlwaysStoppedAnimation(brandViolet),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.lock_rounded, size: 12, color: mint),
                SizedBox(width: 5),
                Text(
                  'End-to-end encrypted',
                  style: TextStyle(fontSize: 10.5, color: textTertiary),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (!widget.showAurora) return content;
    return AuroraBackground(child: content);
  }

  Widget _pulseRing({required double progress}) {
    final opacity = (1 - progress).clamp(0.0, 1.0);
    return Container(
      width: 60 + 108 * progress,
      height: 60 + 108 * progress,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: brandViolet.withValues(alpha: .35 * opacity),
          width: 1.2,
        ),
        gradient: RadialGradient(
          colors: [
            brandPurple.withValues(alpha: .10 * opacity),
            brandPurple.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}

class _AnimatedEllipsisText extends StatefulWidget {
  const _AnimatedEllipsisText({required this.text});

  final String text;

  @override
  State<_AnimatedEllipsisText> createState() => _AnimatedEllipsisTextState();
}

class _AnimatedEllipsisTextState extends State<_AnimatedEllipsisText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final dots = ((_controller.value * 4).floor()).clamp(0, 3);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.text,
              style: heading3.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            SizedBox(
              width: 20,
              child: Text(
                '.' * dots,
                style: heading3.copyWith(fontSize: 17, color: brandViolet),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Blocks interaction while showing a compact glass loader — good for
/// refreshing an existing screen instead of replacing it.
class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({
    super.key,
    required this.loading,
    required this.child,
    this.message = 'Connecting with server',
  });

  final bool loading;
  final Widget child;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (loading)
          Positioned.fill(
            child: Container(
              color: inkBase.withValues(alpha: .62),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
                  decoration: premiumCard(radius: radiusLarge, glow: true),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ConnectingLoader(size: 46),
                      const SizedBox(height: 14),
                      Text(
                        message,
                        style: bodyMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Shimmering placeholder used for instant, skeleton-first data rendering.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.5 + 3 * t, -.3),
              end: Alignment(-.5 + 3 * t, .3),
              colors: const [
                Color(0xFF1F1238),
                Color(0xFF32205A),
                Color(0xFF1F1238),
              ],
              stops: const [0.0, .5, 1.0],
            ),
          ),
        );
      },
    );
  }
}

/// Skeleton card that mirrors an offer / history row while data loads.
class SkeletonListCard extends StatelessWidget {
  const SkeletonListCard({super.key, this.lines = 2});

  final int lines;

  @override
  Widget build(BuildContext context) {
    return GlowCardSkeleton(lines: lines);
  }
}

class GlowCardSkeleton extends StatelessWidget {
  const GlowCardSkeleton({super.key, this.lines = 2});

  final int lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: premiumCard(radius: radiusLarge),
      child: Row(
        children: [
          const ShimmerBox(width: 48, height: 48, radius: 14),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerBox(width: 140, height: 12),
                const SizedBox(height: 9),
                for (var i = 0; i < lines - 1; i++) ...[
                  ShimmerBox(width: 90.0 + i * 30, height: 10),
                  const SizedBox(height: 7),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          const ShimmerBox(width: 54, height: 24, radius: 20),
        ],
      ),
    );
  }
}

/// Bouncing three-dot indicator (used inside buttons/cards).
class BouncingDots extends StatefulWidget {
  const BouncingDots({super.key, this.color = brandViolet, this.size = 6});

  final Color color;
  final double size;

  @override
  State<BouncingDots> createState() => _BouncingDotsState();
}

class _BouncingDotsState extends State<BouncingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final phase = ((_controller.value + i / 3) % 1) * math.pi;
          final dy = math.sin(phase) * 3;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Transform.translate(
              offset: Offset(0, -dy),
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color:
                      widget.color.withValues(alpha: .5 + .5 * (dy.abs() / 3)),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
